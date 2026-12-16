import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/analytics/presentation/analytics.dart';
import '../features/portfolio/presentation/home.dart';
import '../features/ledger/presentation/history.dart';
import '../features/prices/presentation/prices.dart';
import '../features/settings/application/preferences.dart';
import '../features/prices/application/refresh_controller.dart';
import '../features/settings/presentation/profile.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import 'motion.dart';
import 'theme.dart';

/// Five destinations. Home (the merged portfolio summary) sits in the
/// middle as the golden-circle primary action; Prices and Profile are
/// first-class tabs instead of pushed pages. The old Portfolio tab is
/// gone — `/portfolio` deep links redirect to Home (see router.dart).
enum TabKind { prices, transactions, home, analytics, profile }

class GoldShell extends ConsumerWidget {
  const GoldShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(quotesProvider);
    final hidden =
        ref.watch(preferencesProvider).asData?.value.hideBalances ?? true;
    final text = AppLocalizations.of(context)!;
    final labels = [
      text.prices,
      text.transactions,
      text.home,
      text.analytics,
      text.profile,
    ];
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: GoldValueSwitch(
          child: Text(
            labels[navigationShell.currentIndex],
            key: ValueKey('appbar-title-${navigationShell.currentIndex}'),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsetsDirectional.only(end: 12),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const ValueKey('settings-open'),
                  tooltip: text.settings,
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(LucideIcons.settings),
                ),
                IconButton(
                  key: const ValueKey('privacy-action'),
                  tooltip: hidden ? text.show : text.hide,
                  icon: GoldValueSwitch(
                    child: Icon(
                      hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                      key: ValueKey('privacy-icon-$hidden'),
                    ),
                  ),
                  onPressed: () async {
                    try {
                      await ref
                          .read(preferencesProvider.notifier)
                          .setHideBalances(!hidden);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(text.failed)));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: GoldNavBar(
        key: const ValueKey('gold-nav-bar'),
        currentIndex: navigationShell.currentIndex,
        onSelect: _select,
      ),
    );
  }

  void _select(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );
}

/// Custom five-destination bar: equal `Expanded` cells (width/5 each),
/// Home raised as a golden-gradient circle in the centre. Labels hide
/// only when space or text scale demands it — the semantics label is
/// always present, and every cell keeps a ≥48dp tap target.
class GoldNavBar extends StatelessWidget {
  const GoldNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final labels = [
      text.prices,
      text.transactions,
      text.home,
      text.analytics,
      text.profile,
    ];
    const icons = [
      LucideIcons.coins,
      LucideIcons.receiptText,
      LucideIcons.house,
      LucideIcons.chartLine,
      LucideIcons.user,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxWidth < 400 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18;
              return SizedBox(
                height: compact ? 68 : 84,
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: _GoldNavItem(
                          index: i,
                          label: labels[i],
                          icon: icons[i],
                          selected: i == currentIndex,
                          compact: compact,
                          onTap: () => onSelect(i),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GoldNavItem extends StatelessWidget {
  const _GoldNavItem({
    required this.index,
    required this.label,
    required this.icon,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final int index;
  final String label;
  final IconData icon;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCenter = index == 2;
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isCenter)
          // Slightly larger than the side icons with a small lift, kept
          // subtle so the circle never covers content above the bar.
          Transform.translate(
            offset: const Offset(0, -6),
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: goldHeroGradient(context),
                border: Border.all(color: scheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(
                      alpha: selected ? 0.35 : 0.18,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, size: 24, color: scheme.onPrimaryContainer),
            ),
          )
        else
          AnimatedContainer(
            duration: goldMicroDuration,
            curve: goldCurve,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(
              icon,
              size: 24,
              color: selected
                  ? scheme.onPrimaryContainer
                  : scheme.onSurfaceVariant,
            ),
          ),
        if (!compact) ...[
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          key: ValueKey('tab-$index'),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }
}

class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.kind});

  final TabKind kind;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey('tab-page-${kind.name}'),
      child: switch (kind) {
        TabKind.prices => const PricesPage(embedded: true),
        TabKind.transactions => const HistoryPage(),
        TabKind.home => const HomePage(),
        TabKind.analytics => const AnalyticsPage(),
        TabKind.profile => const ProfilePage(embedded: true),
      },
    );
  }
}
