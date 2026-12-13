import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../domain/quote_set.dart';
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
  PublicFeed(this.clock);
  final int Function() clock;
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
      final parser = source == QuoteSource.daleelak
          ? parseDaleelak
          : parseQintar;
      return (
        batch: parser(bytes.takeBytes(), fetchedAtMs: clock()),
        etag: header('etag'),
        cooldown: delay,
      );
    } finally {
      timer.cancel();
      cancel.cancel();
    }
  }
}

/// One coordinator per session. Cache validators are valid only after a
/// successful durable write and are discarded when the store is replaced.
class RefreshCycle {
  RefreshCycle(this.fetch, this.clock);
  final FetchFeed fetch;
  final int Function() clock;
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
      if (!allowed.contains(source) || !active()) continue;
      if ((_next[source] ?? 0) > clock()) continue;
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
        } else if (!_tags.containsKey(source)) {
          throw const FormatException();
        }
        _tags.remove(source);
        if (reply.etag != null) _tags[source] = reply.etag!;
        _failures.remove(source);
        _next[source] =
            clock() +
            (reply.cooldown?.inMilliseconds ?? 0).clamp(300000, 1 << 52);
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
        final count = _failures[source] ?? 0;
        _failures[source] = (count + 1).clamp(0, 4);
        final backoff = const [1, 2, 4, 8, 15][count] * 60000;
        final server = error is QuotaExceeded ? error.delay.inMilliseconds : 0;
        _next[source] = clock() + (server > backoff ? server : backoff);
      }
    }
    return failure;
  }
}
