import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/analytics/presentation/analytics.dart';
import '../features/portfolio/presentation/home.dart';
import '../features/portfolio/presentation/portfolio.dart';
import '../features/ledger/presentation/history.dart';
import '../features/settings/application/preferences.dart';
import '../features/prices/application/refresh_controller.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/presentation/settings_page.dart';
import '../l10n/app_localizations.dart';

enum TabKind { home, portfolio, transactions, analytics, settings }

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
      text.home,
      text.portfolio,
      text.transactions,
      text.analytics,
      text.settings,
    ];
    final icons = [
      Icons.home_outlined,
      Icons.account_balance_wallet_outlined,
      Icons.receipt_long_outlined,
      Icons.show_chart,
      Icons.settings_outlined,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(labels[navigationShell.currentIndex]),
        actions: [
          if (navigationShell.currentIndex != 4)
            IconButton(
              tooltip: hidden ? text.show : text.hide,
              icon: Icon(
                hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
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
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 400 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;
            if (!compact) {
              return NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _select,
                destinations: [
                  for (var i = 0; i < labels.length; i++)
                    NavigationDestination(
                      key: ValueKey('tab-$i'),
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                ],
              );
            }
            return SizedBox(
              height: 80,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Semantics(
                        button: true,
                        selected: navigationShell.currentIndex == i,
                        label: labels[i],
                        child: InkWell(
                          key: ValueKey('tab-$i'),
                          onTap: () => _select(i),
                          child: SizedBox(
                            width: 80,
                            height: 80,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(icons[i]),
                                const SizedBox(height: 4),
                                Text(
                                  labels[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.visible,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _select(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );
}

class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.kind});

  final TabKind kind;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: ValueKey('tab-page-${kind.name}'),
      child: switch (kind) {
        TabKind.settings => const SettingsPage(),
        TabKind.home => const HomePage(),
        TabKind.portfolio => const PortfolioPage(),
        TabKind.transactions => const HistoryPage(),
        TabKind.analytics => const AnalyticsPage(),
      },
    );
  }
}
