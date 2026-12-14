import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../domain/quote_set.dart';
import 'price_diagnostics.dart';
import 'provider_contract.dart';

typedef FeedReply = ({QuoteSet? batch, String? etag, Duration? cooldown});
typedef FetchFeed = Future<FeedReply> Function(QuoteSource source, String? tag);
typedef PersistFeed = Future<bool> Function(QuoteSet batch);

class QuotaExceeded implements Exception {
  const QuotaExceeded(this.delay);
  final Duration delay;
}

Duration? parseDelay(String? value, DateTime now) {
  if (value == null) return null;
  final seconds = int.tryParse(value);
  if (seconds != null && seconds >= 0 && seconds <= 2147483647) {
    return Duration(seconds: seconds);
  }
  try {
    final delay = HttpDate.parse(value).difference(now);
    return delay.isNegative ? Duration.zero : delay;
  } catch (_) {
    return null;
  }
}

class PublicFeed {
  PublicFeed(this.clock, {this._diagnostics = const PriceDiagnostics()});
  final int Function() clock;
  final PriceDiagnostics _diagnostics;
  final Dio _client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 10),
      followRedirects: false,
      validateStatus: (_) => true,
      responseType: ResponseType.stream,
    ),
  );
  void dispose() => _client.close(force: true);
  Future<FeedReply> fetch(QuoteSource source, String? tag) async {
    final url = switch (source) {
      QuoteSource.daleelak => 'https://getdaleelak.com/api/v1/feed.json?asset=gold-24k,gold-21k,gold-18k',
      QuoteSource.qintar => 'https://qintar.app/api/v1/prices/current',
    };
    final cancel = CancelToken();
    final timer = Timer(const Duration(seconds: 15), () => cancel.cancel());
    final stopwatch = Stopwatch()..start();
    _diagnostics.record('prices.request_started provider=${source.name}');
    try {
      final reply = await _client.get<ResponseBody>(
        url,
        options: Options(headers: {'If-None-Match': ?tag}),
        cancelToken: cancel,
      );
      final now = DateTime.fromMillisecondsSinceEpoch(clock(), isUtc: true);
      final header = reply.headers.value;
      Duration? delay = parseDelay(header('retry-after'), now);
      void observe(String name) {
        final wait = parseDelay(header(name), now);
        if (wait != null && (delay == null || wait > delay!)) delay = wait;
      }

      if (header('ratelimit-remaining') == '0') observe('ratelimit-reset');
      final limit = int.tryParse(header('daily-limit') ?? '');
      if (limit != null &&
          (int.tryParse(header('daily-used') ?? '') ?? 0) >= limit) {
        observe('daily-reset');
      }
      _diagnostics.record(
        'prices.http_response provider=${source.name} '
        'status=${reply.statusCode} elapsedMs=${stopwatch.elapsedMilliseconds} '
        'contentType=${_safeContentType(header('content-type'))}'
        '${delay == null ? '' : ' cooldownMs=${delay!.inMilliseconds}'}',
      );
      if (reply.statusCode == 429) {
        throw QuotaExceeded(delay ?? const Duration(minutes: 1));
      }
      if (reply.statusCode == 304 && tag != null) {
        return (batch: null, etag: tag, cooldown: delay);
      }
      if (reply.statusCode != 200) {
        throw const HttpException('Feed unavailable');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in reply.data!.stream.timeout(
        const Duration(seconds: 10),
      )) {
        if (bytes.length + chunk.length > 1048576) {
          throw const FormatException();
        }
        bytes.add(chunk);
      }
      final responseBytes = bytes.length;
      _diagnostics.record(
        'prices.payload_received provider=${source.name} bytes=$responseBytes',
      );
      final parser = source == QuoteSource.daleelak
          ? parseDaleelak
          : parseQintar;
      final batch = parser(bytes.takeBytes(), fetchedAtMs: clock());
      _diagnostics.quoteSet('normalized_response', batch);
      return (batch: batch, etag: header('etag'), cooldown: delay);
    } on FormatException {
      _diagnostics.record(
        'prices.response_rejected provider=${source.name} '
        'reason=invalid_contract elapsedMs=${stopwatch.elapsedMilliseconds}',
      );
      rethrow;
    } on DioException catch (error) {
      _diagnostics.record(
        'prices.request_failed provider=${source.name} '
        'errorType=${error.type.name} elapsedMs=${stopwatch.elapsedMilliseconds}',
      );
      rethrow;
    } on TimeoutException {
      _diagnostics.record(
        'prices.request_failed provider=${source.name} '
        'errorType=timeout elapsedMs=${stopwatch.elapsedMilliseconds}',
      );
      rethrow;
    } finally {
      timer.cancel();
      cancel.cancel();
    }
  }

  String _safeContentType(String? value) {
    if (value == null) return 'unknown';
    final safe = value
        .split(';')
        .first
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_./+-]'), '');
    return safe.substring(0, safe.length.clamp(0, 80));
  }
}

/// One coordinator per session. Cache validators are valid only after a
/// successful durable write and are discarded when the store is replaced.
class RefreshCycle {
  RefreshCycle(
    this.fetch,
    this.clock, {
    this.diagnostics = const PriceDiagnostics(),
  });
  final FetchFeed fetch;
  final int Function() clock;
  final PriceDiagnostics diagnostics;
  final _tags = <QuoteSource, String>{};
  final _next = <QuoteSource, int>{};
  final _failures = <QuoteSource, int>{};
  Future<QuoteFailure?> run(
    Set<QuoteSource> allowed,
    PersistFeed save,
    bool Function() active,
  ) async {
    QuoteFailure? failure;
    for (final source in QuoteSource.values) {
      if (!allowed.contains(source)) continue;
      if (!active()) break;
      if ((_next[source] ?? 0) > clock()) {
        diagnostics.record(
          'prices.provider_skipped provider=${source.name} reason=cooldown',
        );
        continue;
      }
      try {
        final reply = await fetch(source, _tags[source]);
        if (!active()) return null;
        final q = reply.batch;
        if (q != null) {
          if (q.source != source) throw const FormatException();
          final persisted = await save(q);
          if (!persisted) {
            if (!active()) return null;
            throw StateError('Feed batch was not persisted');
          }
          diagnostics.quoteSet('persisted_batch', q, evaluatedAtMs: clock());
        } else if (!_tags.containsKey(source)) {
          throw const FormatException();
        }
        _tags.remove(source);
        if (reply.etag != null) _tags[source] = reply.etag!;
        _failures.remove(source);
        final providerDelay = reply.cooldown?.inMilliseconds ?? 0;
        final minSuccessDelay = _minimumDelayMs(source, success: true);
        final successDelay = providerDelay > minSuccessDelay
            ? providerDelay
            : minSuccessDelay;
        _next[source] =
            clock() + (successDelay > 1 << 52 ? 1 << 52 : successDelay);
        if (q != null &&
            q.complete &&
            q.freshness(clock()) == Freshness.fresh) {
          return null;
        }
      } catch (error) {
        failure = switch (error) {
          QuotaExceeded() => QuoteFailure.rateLimit,
          FormatException() || RangeError() => QuoteFailure.invalid,
          TimeoutException() => QuoteFailure.timeout,
          DioException e
              when e.type == DioExceptionType.connectionTimeout ||
                  e.type == DioExceptionType.receiveTimeout ||
                  e.type == DioExceptionType.cancel =>
            QuoteFailure.timeout,
          _ => QuoteFailure.offline,
        };
        diagnostics.record(
          'prices.provider_failed provider=${source.name} failure=${failure.name}',
        );
        final count = _failures[source] ?? 0;
        _failures[source] = (count + 1).clamp(0, 4);
        final backoff = const [1, 2, 4, 8, 15][count] * 60000;
        final server = error is QuotaExceeded ? error.delay.inMilliseconds : 0;
        final requestedRetry = server > backoff ? server : backoff;
        final retryDelay = requestedRetry > 1 << 52 ? 1 << 52 : requestedRetry;
        final minFailureDelay = _minimumDelayMs(source, success: false);
        _next[source] =
            clock() +
            (retryDelay > minFailureDelay ? retryDelay : minFailureDelay);
      }
    }
    return failure;
  }

  int _minimumDelayMs(QuoteSource source, {required bool success}) =>
      switch (source) {
        QuoteSource.daleelak =>
          success
              ? const Duration(minutes: 5).inMilliseconds
              : Duration.zero.inMilliseconds,
        QuoteSource.qintar =>
          success
              ? const Duration(hours: 1).inMilliseconds
              : const Duration(minutes: 15).inMilliseconds,
      };
}
