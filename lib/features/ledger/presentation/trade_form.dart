import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/decimal.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/application/preferences.dart';
import '../application/ledger_controller.dart';
import '../data/trade_record.dart';
import '../data/trade_repository.dart';
import '../domain/replay.dart';
import 'trade_ui.dart';

class TradeFormPage extends ConsumerWidget {
  const TradeFormPage({super.key, this.transactionId, this.sell = false});
  final String? transactionId;
  final bool sell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final ledger = ref.watch(ledgerProvider).asData?.value;
    final hidden =
        ref.watch(preferencesProvider).asData?.value.hideBalances ?? true;
    final id = int.tryParse(transactionId ?? '');
    final record = ledger?.records.where((r) => r.trade.id == id).firstOrNull;
    if (ledger == null || hidden || (transactionId != null && record == null)) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: ledger == null
              ? const CircularProgressIndicator()
              : hidden
              ? FilledButton.icon(
                  icon: const Icon(LucideIcons.eye),
                  label: Text(t.show),
                  onPressed: () async {
                    try {
                      await ref
                          .read(preferencesProvider.notifier)
                          .setHideBalances(false);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(t.failed)));
                      }
                    }
                  },
                )
              : Text(t.missingRecord),
        ),
      );
    }
    return _Editor(
      key: ValueKey(transactionId),
      original: record,
      sell: sell,
      ledger: ledger,
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({
    super.key,
    required this.original,
    required this.sell,
    required this.ledger,
  });
  final TradeRecord? original;
  final bool sell;
  final LedgerSnapshot ledger;
  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final _weight = TextEditingController(),
      _amount = TextEditingController(),
      _note = TextEditingController();
  final _weightFocus = FocusNode(),
      _amountFocus = FocusNode(),
      _noteFocus = FocusNode();
  final _dateFocus = FocusNode();
  late Kind _kind;
  late int _karat, _when;
  late InputMode _mode;
  bool _dirty = false, _submitting = false, _submitted = false;
  String? _failure;
  late int _revision;

  @override
  void initState() {
    super.initState();
    final trade = widget.original?.trade;
    _revision = widget.ledger.revision;
    _when = trade?.timeMs ?? ref.read(clockProvider)();
    _kind = trade?.kind ?? (widget.sell ? Kind.sell : Kind.buy);
    _karat =
        trade?.karat ??
        (_kind == Kind.sell
            ? karats
                  .where((k) => (widget.ledger.positions[k]?.mg ?? 0) > 0)
                  .firstOrNull
            : null) ??
        24;
    _mode = trade?.mode ?? InputMode.perGram;
    if (trade != null) {
      _weight.text = inputDecimal(trade.mg, 3);
      _amount.text = inputDecimal(trade.input, 2);
      _note.text = widget.original!.note ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_weight, _amount, _note]) {
      c.dispose();
    }
    for (final f in [_weightFocus, _amountFocus, _noteFocus, _dateFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  void _change([VoidCallback? action]) {
    setState(() {
      action?.call();
      _dirty = true;
      _failure = null;
    });
  }

  Future<void> _chooseTime(AppLocalizations t) async {
    final original = DateTime.fromMillisecondsSinceEpoch(_when);
    final now = DateTime.fromMillisecondsSinceEpoch(ref.read(clockProvider)());
    final day = await showDatePicker(
      context: context,
      initialDate: original.isAfter(now) ? now : original,
      firstDate: DateTime.fromMillisecondsSinceEpoch(0),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(original),
    );
    if (time == null || !mounted) return;
    final local = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    if (local.hour != time.hour ||
        local.minute != time.minute ||
        local.day != day.day) {
      setState(() => _failure = t.invalidTime);
      return;
    }
    final offsets = {
      for (final delta in [-1, 0, 1])
        local.add(Duration(days: delta)).timeZoneOffset,
    };
    final candidates = offsets
        .map((offset) => local.add(local.timeZoneOffset - offset))
        .where(
          (d) =>
              d.hour == time.hour &&
              d.minute == time.minute &&
              d.day == day.day,
        )
        .toList();
    final chosen = candidates.length == 1
        ? local
        : await showDialog<DateTime>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(t.dateTime),
              children: [
                for (final d in candidates)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, d),
                    child: Text(
                      '${t.instant(d.millisecondsSinceEpoch)} (UTC${d.timeZoneOffset.isNegative ? '-' : '+'}${d.timeZoneOffset.inHours.abs()}:${d.timeZoneOffset.inMinutes.abs().remainder(60).toString().padLeft(2, '0')})',
                    ),
                  ),
              ],
            ),
          );
    if (chosen != null && mounted) {
      _change(() => _when = chosen.millisecondsSinceEpoch);
    }
  }

  Future<void> _save(
    Mutation mutation,
    int revision,
    AppLocalizations t,
  ) async {
    if (_submitting) return;
    if (_revision != revision) {
      setState(() {
        _revision = revision;
        _failure = t.changed;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _failure = null;
    });
    try {
      await ref
          .read(ledgerProvider.notifier)
          .apply(mutation, expectedRevision: revision);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _failure = t.tradeError(e);
        });
      }
      return;
    }
    if (!mounted) return;
    // Clear submitting/dirty first, otherwise the PopScope below vetoes
    // the pop and the user stays on the form after a successful save.
    setState(() {
      _submitting = false;
      _dirty = false;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.saved)));
    leaveTrade(context);
  }

  Future<void> _cancel(AppLocalizations t) async {
    if (_submitting) return;
    if (!_dirty || await confirmTrade(context, t.discard, t.done)) {
      if (mounted) leaveTrade(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final now = ref.read(clockProvider)();
    final id = widget.original?.trade.id;
    final ledger = widget.ledger;
    final trades = ledger.records.map((r) => r.trade).toList();
    final errors = <FocusNode, String>{};
    int? parse(TextEditingController input, FocusNode field, int decimals) {
      try {
        return parseAmount(input.text, decimals: decimals);
      } on RangeError catch (e) {
        errors[field] = e.message == 'overflow' ? t.overflow : t.invalid;
      } on FormatException {
        final pieces = input.text.trim().split(RegExp('[.٫]'));
        errors[field] = pieces.length == 2 && pieces.last.length > decimals
            ? t.precision
            : t.invalid;
      }
      return null;
    }

    final mg = parse(_weight, _weightFocus, 3);
    final price = parse(_amount, _amountFocus, 2);
    if (_when > now || _when < 0) errors[_dateFocus] = t.future;
    if (_note.text.trim().runes.length > 500) errors[_noteFocus] = t.noteLimit;
    Mutation? proposal;
    TradeEffect? effect;
    int? available;
    try {
      if (_kind == Kind.sell && errors[_dateFocus] == null) {
        final earlier = trades.where(
          (trade) =>
              trade.id != id &&
              (trade.timeMs < _when ||
                  (trade.timeMs == _when && (id == null || trade.id < id))),
        );
        available = replay(earlier, nowMs: now)[_karat]!.mg;
        if (mg != null && mg > available) errors[_weightFocus] = t.oversell;
      }
      if (mg != null && price != null && errors.isEmpty) {
        final draft = (
          timeMs: _when,
          kind: _kind,
          karat: _karat,
          mg: mg,
          input: price,
          mode: _mode,
        );
        proposal = id == null
            ? Mutation.add(draft, note: _note.text)
            : Mutation.edit(id, draft, note: _note.text);
        effect = preview(
          trades,
          proposal,
          now,
          baseRevision: ledger.revision,
        ).effect;
      }
    } on Oversell {
      errors[_weightFocus] = t.historyConflict;
    } on RangeError catch (e) {
      errors[_amountFocus] = e.message == 'amount' ? t.invalid : t.overflow;
    }

    final title = t.kindLabel(_kind);
    final sale = _kind == Kind.sell;
    // Save lives outside the scrollable form: the preview card appears above
    // it as amounts are typed, which would otherwise push Save off-screen
    // (and unmount it from the viewport cache) on short screens.
    final saveButton = FilledButton(
      key: const ValueKey('save-trade'),
      onPressed: _submitting
          ? null
          : () {
              if (errors.isNotEmpty) {
                setState(() => _submitted = true);
                for (final field in [
                  _weightFocus,
                  _amountFocus,
                  _dateFocus,
                  _noteFocus,
                ]) {
                  if (errors.containsKey(field)) {
                    field.requestFocus();
                    break;
                  }
                }
                return;
              }
              if (proposal != null) {
                _save(proposal, ledger.revision, t);
              }
            },
      child: Text(_submitting ? t.loading : t.save),
    );
    return PopScope(
      canPop: !_dirty && !_submitting,
      onPopInvokedWithResult: (popped, result) {
        if (!popped) _cancel(t);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(id == null ? title : t.edit)),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Row(
                children: [
                  Expanded(child: saveButton),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => _cancel(t),
                    child: Text(t.cancel),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _submitting,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final kind in Kind.values)
                          ChoiceChip(
                            label: Text(t.kindLabel(kind)),
                            selected: _kind == kind,
                            onSelected: (selected) {
                              if (selected) _change(() => _kind = kind);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final k in karats)
                          ChoiceChip(
                            key: ValueKey('karat-$k'),
                            label: Text(t.karatLabel(k)),
                            selected: k == _karat,
                            onSelected: (selected) {
                              if (selected) _change(() => _karat = k);
                            },
                          ),
                      ],
                    ),
                    if (available != null)
                      Metric(t.available, t.mass(available)),
                    const SizedBox(height: 16),
                    _numberField(
                      'weight',
                      t.weight,
                      _weight,
                      _weightFocus,
                      errors,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final m in InputMode.values)
                          ChoiceChip(
                            key: ValueKey('mode-${m.name}'),
                            label: Text(t.modeLabel(m)),
                            selected: _mode == m,
                            onSelected: (selected) {
                              if (selected) {
                                _change(() {
                                  _mode = m;
                                  _amount.clear();
                                });
                              }
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      'amount',
                      '${t.modeLabel(_mode)}${_mode == InputMode.perGram ? ' (${t.currency})' : ''}',
                      _amount,
                      _amountFocus,
                      errors,
                    ),
                    Text(
                      sale ? t.received : t.paid,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('trade-time'),
                      focusNode: _dateFocus,
                      onPressed: () => _chooseTime(t),
                      icon: const Icon(LucideIcons.clock),
                      label: Text('${t.dateTime}\n${t.instant(_when)}'),
                    ),
                    if (errors[_dateFocus] != null) _error(errors[_dateFocus]!),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('trade-note'),
                      controller: _note,
                      focusNode: _noteFocus,
                      minLines: 1,
                      maxLines: 4,
                      onChanged: (_) => _change(),
                      decoration: InputDecoration(
                        labelText: t.note,
                        border: const OutlineInputBorder(),
                        errorText: errors[_noteFocus],
                        errorMaxLines: 4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (effect != null)
                      InfoCard(
                        tinted: true,
                        children: [
                          Text(
                            t.preview,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Metric(
                            t.total,
                            t.money(effect.total),
                            emphasis: true,
                          ),
                          if (sale) ...[
                            Metric(t.allocation, t.money(effect.allocatedCost)),
                            Metric(
                              t.realized,
                              t.money(effect.saleDelta, signed: true),
                            ),
                          ],
                        ],
                      ),
                    if (_failure != null) _error(_failure!),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _numberField(
    String name,
    String label,
    TextEditingController controller,
    FocusNode node,
    Map<FocusNode, String> errors,
  ) => TextField(
    key: ValueKey('trade-$name'),
    controller: controller,
    focusNode: node,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: (_) => _change(),
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      errorText: _submitted || controller.text.isNotEmpty ? errors[node] : null,
      errorMaxLines: 6,
    ),
  );

  Widget _error(String message) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
