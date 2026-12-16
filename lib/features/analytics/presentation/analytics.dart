import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../ledger/application/ledger_controller.dart';
import '../../ledger/presentation/trade_ui.dart';
import '../../prices/application/refresh_controller.dart';
import '../../prices/data/quote_repository.dart';
import '../../prices/domain/quote_set.dart';
import '../../settings/application/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/timeline.dart';

const _dayMs = Duration.millisecondsPerDay;

/// Replays committed ledger and approved quote observations on demand.
final analyticsPointsProvider = FutureProvider<List<Point>>((ref) async {
  final ledger = await ref.watch(ledgerProvider.future);
  final now = ref.watch(clockProvider)();
  final repository = ref.watch(quoteRepositoryProvider);
  ref.watch(quotesProvider);
  final batches = repository.allowed.isEmpty
      ? <QuoteSet>[]
      : (await loadQuoteSets(
          await ref.watch(databaseProvider).open(),
          asOfMs: now,
        )).where((set) => repository.allowed.contains(set.source)).toList();
  return deriveTimeline(
    ledger.records.map((record) => record.trade),
    batches,
    now,
  );
});

class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});

  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage> {
  int? _rangeDays = 30;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final state = ref.watch(analyticsPointsProvider);
    final points = state.value;
    final hidden =
        ref.watch(preferencesProvider).asData?.value.hideBalances ?? true;
    final now = DateTime.fromMillisecondsSinceEpoch(ref.watch(clockProvider)());
    final visible = points == null
        ? const <Point>[]
        : inRange(points, now, _rangeDays);

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              InfoCard(
                children: [
                  SegmentedButton<int?>(
                    segments: [
                      ButtonSegment(value: 7, label: Text(l.week)),
                      ButtonSegment(value: 30, label: Text(l.month)),
                      ButtonSegment(value: null, label: Text(l.all)),
                    ],
                    selected: {_rangeDays},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        setState(() => _rangeDays = selection.first),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (state.isLoading && points == null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: CircularProgressIndicator(semanticsLabel: l.loading),
                  ),
                )
              else if (state.hasError && points == null)
                _Failure(
                  onRetry: () => ref.invalidate(analyticsPointsProvider),
                  label: l,
                )
              else if (points == null || points.isEmpty)
                EmptyState(
                  icon: LucideIcons.chartLine,
                  message: l.noHistory,
                  textKey: const ValueKey('analytics-no-history'),
                )
              else if (visible.isEmpty)
                EmptyState(
                  icon: LucideIcons.calendarRange,
                  message: l.noRange,
                  textKey: const ValueKey('analytics-no-range'),
                )
              else ...[
                if (hidden)
                  _RevealBalances(
                    onReveal: () {
                      _reveal(l);
                    },
                    label: l,
                  ),
                _ChartCard(
                  labels: l,
                  title: l.value,
                  label: l.value,
                  color: Theme.of(context).colorScheme.primary,
                  points: visible,
                  value: (point) => point.amount,
                  hidden: hidden,
                  rangeDays: _rangeDays,
                  labelForX: (x) => DateFormat.MMMd(l.localeName).format(
                    DateTime.fromMillisecondsSinceEpoch(
                      _axisInstant(visible, x),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _GainCard(
                  points: visible,
                  hidden: hidden,
                  rangeDays: _rangeDays,
                  label: l,
                ),
                if (state.hasError) ...[
                  const SizedBox(height: 12),
                  Text(l.failed),
                  TextButton(
                    onPressed: () => ref.invalidate(analyticsPointsProvider),
                    child: Text(l.retry),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  l.chartList,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                for (final (index, point) in visible.reversed.indexed)
                  _PointTile(
                    point: point,
                    label: l,
                    delay: Duration(milliseconds: 60 * (index % 5)),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reveal(AppLocalizations l) async {
    try {
      await ref.read(preferencesProvider.notifier).setHideBalances(false);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.failed)));
      }
    }
  }
}

int _axisInstant(List<Point> points, double dayOffset) =>
    points.first.at + (dayOffset * _dayMs).round();

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.labels,
    required this.title,
    required this.label,
    required this.color,
    required this.points,
    required this.value,
    required this.hidden,
    required this.rangeDays,
    required this.labelForX,
  });

  final AppLocalizations labels;
  final String title;
  final String label;
  final Color color;
  final List<Point> points;
  final int? Function(Point) value;
  final bool hidden;
  final int? rangeDays;
  final String Function(double) labelForX;

  @override
  Widget build(BuildContext context) => InfoCard(
    delay: const Duration(milliseconds: 70),
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      _legend(color, label),
      const SizedBox(height: 8),
      if (hidden)
        _MaskedChart()
      else
        ExcludeSemantics(
          child: SizedBox(
            height: 220,
            child: _lineChart(
              points: points,
              primary: value,
              primaryColor: color,
              labelForX: labelForX,
              rangeDays: rangeDays,
              labels: labels,
            ),
          ),
        ),
    ],
  );
}

class _GainCard extends StatelessWidget {
  const _GainCard({
    required this.points,
    required this.hidden,
    required this.rangeDays,
    required this.label,
  });
  final List<Point> points;
  final bool hidden;
  final int? rangeDays;
  final AppLocalizations label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final realizedColor = theme.colorScheme.primary;
    final unrealizedColor = theme.colorScheme.tertiary;
    return InfoCard(
      delay: const Duration(milliseconds: 140),
      children: [
        Text(label.combined, style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            _legend(realizedColor, label.realized),
            _legend(unrealizedColor, label.unrealized),
          ],
        ),
        const SizedBox(height: 8),
        if (hidden)
          _MaskedChart()
        else
          ExcludeSemantics(
            child: SizedBox(
              height: 220,
              child: _gainChart(
                points: points,
                realizedColor: realizedColor,
                unrealizedColor: unrealizedColor,
                label: label,
                rangeDays: rangeDays,
              ),
            ),
          ),
      ],
    );
  }
}

Widget _legend(Color color, String label) => Wrap(
  crossAxisAlignment: WrapCrossAlignment.center,
  spacing: 8,
  children: [
    Container(
      width: 20,
      height: 5,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
    ),
    const SizedBox(width: 8),
    Text(label),
  ],
);

class _MaskedChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('analytics-masked-chart'),
    label: AppLocalizations.of(context)!.hidden,
    excludeSemantics: true,
    child: const SizedBox(
      height: 220,
      width: double.infinity,
      child: Center(child: Text('••••')),
    ),
  );
}

Widget _lineChart({
  required List<Point> points,
  required int? Function(Point) primary,
  required Color primaryColor,
  required String Function(double) labelForX,
  required int? rangeDays,
  required AppLocalizations labels,
}) {
  final origin = points.first.at;
  final spans = _spanDays(points, rangeDays);
  final fresh = <FlSpot>[];
  final marked = <FlSpot>[];
  final values = <double>[];
  Point? previous;
  for (final point in points) {
    final amount = primary(point);
    final x = _x(point, origin);
    if (amount == null) {
      fresh.add(FlSpot.nullSpot);
      marked.add(FlSpot.nullSpot);
    } else {
      final y = amount.toDouble();
      values.add(y);
      final isFresh = point.status == Freshness.fresh;
      if (isFresh && previous != null && !joinsPrices(previous, point)) {
        fresh.add(FlSpot.nullSpot);
      }
      fresh.add(isFresh ? FlSpot(x, y) : FlSpot.nullSpot);
      marked.add(isFresh ? FlSpot.nullSpot : FlSpot(x, y));
    }
    previous = point;
  }
  if (values.isEmpty) return _emptyPlot();
  final bounds = _bounds(values);
  final bars = <LineChartBarData>[
    if (fresh.any((spot) => spot != FlSpot.nullSpot))
      _bar(fresh, primaryColor, width: 3, showDots: false, area: true),
    if (marked.any((spot) => spot != FlSpot.nullSpot))
      _bar(
        marked,
        primaryColor.withValues(alpha: .65),
        width: 0,
        showDots: true,
      ),
  ];
  return LineChart(
    LineChartData(
      minX: 0,
      maxX: spans,
      minY: bounds.$1,
      maxY: bounds.$2,
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (spots) => [
            for (final spot in spots)
              if (spot.y.isFinite)
                LineTooltipItem(
                  '${labelForX(spot.x)}: ${labels.money(spot.y.round())}',
                  const TextStyle(fontSize: 12),
                ),
          ],
        ),
      ),
      gridData: FlGridData(
        getDrawingHorizontalLine: (value) => FlLine(
          color: value == 0 ? Colors.grey : Colors.grey.withValues(alpha: .2),
          strokeWidth: value == 0 ? 1.5 : 1,
        ),
      ),
      titlesData: _titles(labelForX, spans),
      borderData: FlBorderData(show: false),
      lineBarsData: bars,
    ),
  );
}

Widget _gainChart({
  required List<Point> points,
  required Color realizedColor,
  required Color unrealizedColor,
  required AppLocalizations label,
  required int? rangeDays,
}) {
  final origin = points.first.at;
  final spans = _spanDays(points, rangeDays);
  final realized = <FlSpot>[];
  final unrealized = <FlSpot>[];
  final unrealizedMarks = <FlSpot>[];
  final allValues = <double>[];
  Point? previous;
  for (final point in points) {
    final x = _x(point, origin);
    final realizedValue = point.realized.toDouble();
    allValues.add(realizedValue);
    // Realized results come from the ledger and remain valid without a quote.
    realized.add(FlSpot(x, realizedValue));
    final open = point.unrealized;
    if (open == null) {
      unrealized.add(FlSpot.nullSpot);
      unrealizedMarks.add(FlSpot.nullSpot);
    } else {
      final y = open.toDouble();
      allValues.add(y);
      final isFresh = point.status == Freshness.fresh;
      if (isFresh && previous != null && !joinsPrices(previous, point)) {
        unrealized.add(FlSpot.nullSpot);
      }
      unrealized.add(isFresh ? FlSpot(x, y) : FlSpot.nullSpot);
      unrealizedMarks.add(isFresh ? FlSpot.nullSpot : FlSpot(x, y));
    }
    previous = point;
  }
  final bounds = _bounds(allValues, includeZero: true);
  final bars = <LineChartBarData>[
    _bar(realized, realizedColor, width: 3, showDots: false, area: true),
    if (unrealized.any((spot) => spot != FlSpot.nullSpot))
      _bar(unrealized, unrealizedColor, width: 3, showDots: false, area: true),
    if (unrealizedMarks.any((spot) => spot != FlSpot.nullSpot))
      _bar(
        unrealizedMarks,
        unrealizedColor.withValues(alpha: .65),
        width: 0,
        showDots: true,
      ),
  ];
  return LineChart(
    LineChartData(
      minX: 0,
      maxX: spans,
      minY: bounds.$1,
      maxY: bounds.$2,
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (spots) => [
            for (final spot in spots)
              if (spot.y.isFinite)
                LineTooltipItem(
                  '${spot.barIndex == 1 ? label.unrealized : label.realized}: ${label.money(spot.y.round(), signed: true)}',
                  const TextStyle(fontSize: 12),
                ),
          ],
        ),
      ),
      gridData: FlGridData(
        getDrawingHorizontalLine: (value) => FlLine(
          color: value == 0 ? Colors.grey : Colors.grey.withValues(alpha: .2),
          strokeWidth: value == 0 ? 1.5 : 1,
        ),
      ),
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          HorizontalLine(y: 0, color: Colors.grey, strokeWidth: 1.5),
        ],
      ),
      titlesData: _titles(
        (x) => DateFormat.MMMd(
          label.localeName,
        ).format(DateTime.fromMillisecondsSinceEpoch(_axisInstant(points, x))),
        spans,
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: bars,
    ),
  );
}

LineChartBarData _bar(
  List<FlSpot> spots,
  Color color, {
  required double width,
  required bool showDots,
  bool area = false,
}) => LineChartBarData(
  spots: spots,
  color: color,
  barWidth: width,
  isCurved: false,
  belowBarData: BarAreaData(
    show: area,
    gradient: LinearGradient(
      colors: [color.withValues(alpha: .22), color.withValues(alpha: 0)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
  ),
  dotData: FlDotData(
    show: showDots,
    getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
      radius: 4,
      color: color,
      strokeWidth: 1,
      strokeColor: Colors.white,
    ),
  ),
);

FlTitlesData _titles(String Function(double) labelForX, double span) =>
    FlTitlesData(
      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 36,
          interval: math.max(1, span / 3),
          getTitlesWidget: (value, meta) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              labelForX(value),
              maxLines: 1,
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ),
      ),
    );

Widget _emptyPlot() => const Center(child: Icon(LucideIcons.minus));

double _x(Point point, int originMs) => (point.at - originMs) / _dayMs;

double _spanDays(List<Point> points, int? rangeDays) {
  if (rangeDays != null) return math.max(1, rangeDays - 1).toDouble();
  if (points.length < 2) return 1;
  return math.max(1, _x(points.last, points.first.at));
}

(double, double) _bounds(List<double> values, {bool includeZero = false}) {
  final min =
      (includeZero
              ? math.min(0, values.reduce(math.min))
              : values.reduce(math.min))
          .toDouble();
  final max =
      (includeZero
              ? math.max(0, values.reduce(math.max))
              : values.reduce(math.max))
          .toDouble();
  final pad = math.max((max - min) * .1, 1).toDouble();
  return (min - pad, max + pad);
}

class _PointTile extends StatelessWidget {
  const _PointTile({
    required this.point,
    required this.label,
    this.delay = Duration.zero,
  });
  final Point point;
  final AppLocalizations label;
  final Duration delay;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: InfoCard(
      delay: delay,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label.instant(point.at),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            StatusPill(
              _freshnessText(label, point.status),
              color: switch (point.status) {
                Freshness.fresh => Theme.of(context).colorScheme.primary,
                Freshness.stale => Theme.of(context).colorScheme.tertiary,
                _ => Theme.of(context).colorScheme.onSurfaceVariant,
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        Metric(
          label.value,
          point.amount == null ? label.unavailable : label.money(point.amount),
        ),
        Metric(
          label.realized,
          label.money(point.realized, signed: true),
          valueColor: gainColor(context, point.realized),
        ),
        Metric(
          label.unrealized,
          point.unrealized == null
              ? label.unavailable
              : label.money(point.unrealized, signed: true),
          valueColor: point.unrealized == null
              ? null
              : gainColor(context, point.unrealized!),
        ),
      ],
    ),
  );
}

String _freshnessText(AppLocalizations label, Freshness status) =>
    switch (status) {
      Freshness.fresh => label.fresh,
      Freshness.stale => label.stale,
      Freshness.unknown => label.unknown,
      Freshness.unavailable => label.unavailable,
    };

class _RevealBalances extends StatelessWidget {
  const _RevealBalances({required this.onReveal, required this.label});
  final VoidCallback onReveal;
  final AppLocalizations label;
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FilledButton.icon(
        onPressed: onReveal,
        icon: const Icon(LucideIcons.eye),
        label: Text(label.show),
      ),
    ),
  );
}

class _Failure extends StatelessWidget {
  const _Failure({required this.onRetry, required this.label});
  final VoidCallback onRetry;
  final AppLocalizations label;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label.failed),
      TextButton(onPressed: onRetry, child: Text(label.retry)),
    ],
  );
}
