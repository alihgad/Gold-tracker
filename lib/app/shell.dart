import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/presentation/settings_page.dart';
import '../l10n/app_localizations.dart';

enum TabKind { home, portfolio, transactions, analytics, settings }

class GoldShell extends StatelessWidget {
  const GoldShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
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
      appBar: AppBar(title: Text(labels[navigationShell.currentIndex])),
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
    if (kind == TabKind.settings) return const SettingsPage();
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
    final index = TabKind.values.indexOf(kind);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icons[index], size: 40),
            const SizedBox(height: 16),
            Text(labels[index], key: ValueKey('tab-page-${kind.name}')),
          ],
        ),
      ),
    );
  }
}
