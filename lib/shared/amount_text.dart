import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/settings/application/preferences.dart';
import '../l10n/app_localizations.dart';

/// Renders personal amounts and quantities without leaking their value to
/// assistive technology while privacy masking is enabled.
class AmountText extends ConsumerWidget {
  const AmountText(this.value, {super.key, this.style, this.width = 64});

  final String value;
  final TextStyle? style;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final hidden = preferences.asData?.value.hideBalances ?? true;
    if (!hidden) return Text(value, style: style);

    final label = AppLocalizations.of(context)!.hidden;
    return Semantics(
      key: const ValueKey('masked-amount'),
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Text('••••', style: style, textAlign: TextAlign.center),
      ),
    );
  }
}
