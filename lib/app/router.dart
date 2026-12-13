import '../features/ledger/presentation/trade_detail.dart';
import '../features/ledger/presentation/trade_form.dart';
import '../features/backup/presentation/backup.dart';
import '../features/prices/presentation/prices.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/ledger/application/ledger_controller.dart';
import '../features/settings/application/preferences.dart';
import '../features/settings/presentation/onboarding.dart';
import '../features/settings/presentation/profile.dart';
import '../features/settings/presentation/settings_page.dart';
import '../l10n/app_localizations.dart';
import 'shell.dart';

final initialRouteProvider = Provider<String?>((ref) => null);

final appRouterProvider = Provider<GoRouter>((ref) {
  var pendingRoute = '/home';
  late final GoRouter router;
  router = GoRouter(
    initialLocation: ref.watch(initialRouteProvider),
    redirect: (context, state) {
      final path = state.uri.path;
      final preferences = ref.read(preferencesProvider);
      final ledger = ref.read(ledgerProvider);
      if (preferences.isLoading || ledger.isLoading) {
        if (path != '/startup') pendingRoute = _safeRoot(path);
        return path == '/startup' ? null : '/startup';
      }
      if (preferences.hasError) {
        return path == '/settings-error' ? null : '/settings-error';
      }
      if (ledger.hasError) return path == '/startup' ? null : '/startup';
      final saved = preferences.asData!.value;
      if (path == '/startup') {
        if (!saved.onboardingComplete) {
          return Uri(
            path: '/welcome',
            queryParameters: {'continue': pendingRoute},
          ).toString();
        }
        return pendingRoute;
      }
      if (!saved.onboardingComplete && path != '/welcome') {
        pendingRoute = _safeRoot(path);
        return Uri(
          path: '/welcome',
          queryParameters: {'continue': pendingRoute},
        ).toString();
      }
      if (saved.onboardingComplete && path == '/welcome') {
        return _safeRoot(state.uri.queryParameters['continue'] ?? '/home');
      }
      if (path == '/' || path.isEmpty) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/startup',
        builder: (context, state) => const StartupPage(),
      ),
      GoRoute(
        path: '/settings-error',
        builder: (context, state) => const SettingsErrorPage(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => WelcomePage(
          continueTo: _safeRoot(
            state.uri.queryParameters['continue'] ?? '/home',
          ),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) =>
            TransactionDetailPage(transactionId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/prices', builder: (_, _) => const PricesPage()),
      GoRoute(path: '/backup', builder: (_, _) => const BackupPage()),
      GoRoute(
        path: '/trade/new',
        builder: (_, state) =>
            TradeFormPage(sell: state.uri.queryParameters['kind'] == 'sell'),
      ),
      GoRoute(
        path: '/trade/:id/edit',
        builder: (_, state) =>
            TradeFormPage(transactionId: state.pathParameters['id']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            GoldShell(navigationShell: navigationShell),
        branches: [
          _branch('/home', TabKind.home),
          _branch('/portfolio', TabKind.portfolio),
          _branch('/transactions', TabKind.transactions),
          _branch('/analytics', TabKind.analytics),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text(AppLocalizations.of(context)!.failed)),
    ),
  );
  ref.listen(preferencesProvider, (_, _) => router.refresh());
  ref.listen(ledgerProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, TabKind kind) => StatefulShellBranch(
  routes: [
    GoRoute(
      path: path,
      builder: (context, state) => TabPage(kind: kind),
    ),
  ],
);

String _safeRoot(String path) {
  if (path == '/home' ||
      path == '/portfolio' ||
      path == '/transactions' ||
      path == '/analytics' ||
      path == '/settings' ||
      path == '/prices' ||
      path == '/backup' ||
      path == '/profile') {
    return path;
  }
  if (path.startsWith('/transactions/')) return '/transactions';
  return '/home';
}

final class StartupPage extends StatelessWidget {
  const StartupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: CircularProgressIndicator(semanticsLabel: text.loading),
      ),
    );
  }
}

final class SettingsErrorPage extends ConsumerWidget {
  const SettingsErrorPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text.storageFailed),
            TextButton(
              onPressed: () => ref.invalidate(preferencesProvider),
              child: Text(text.retry),
            ),
          ],
        ),
      ),
    );
  }
}
