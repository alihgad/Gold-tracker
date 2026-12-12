# Project layout

From repository root, only when pubspec.yaml and Flutter source are absent, run
`flutter create --platforms=android,ios --org com.example --project-name gold_tracker --no-pub .`
Preserve documentation and inspect generated identifiers on both platforms. Record them as provisional. Use flutter pub add for packages in ARCHITECTURE as needed, flutter_localizations from SDK, intl compatible with SDK, integration_test from SDK for device tests. Use url_launcher for required credit links. Keep generated platform files and pubspec.lock in Git. Exclude local SDK paths, keys, builds and user files.

```
lib/
  main.dart
  app/{app,router,shell,theme}.dart
  core/{database,migrations,clock,decimal,failures}.dart
  l10n/{app_en,app_ar}.arb
  shared/{amount_text,privacy_cover,quote_credit}.dart
  features/
    ledger/{domain/{trade,position,replay,valuation},data/trade_repository,application/ledger_controller,presentation/{trade_form,history,trade_detail}}.dart
    portfolio/presentation/{home,portfolio}.dart
    prices/{domain/quote_set,data/{daleelak,qintar,quote_repository},application/refresh_controller,presentation/prices}.dart
    analytics/{domain/timeline,presentation/analytics}.dart
    settings/{data/settings_repository,application/preferences,presentation/{onboarding,profile,settings}}.dart
    security/{application/lock_controller,presentation/unlock}.dart
    backup/{data/{envelope,restore},application/backup_controller,presentation/backup}.dart
test/{features,fixtures,shared}/
integration_test/{ledger,restore,privacy}_test.dart
```

Braces list alternatives. Create files when used. Mirror source paths under test with _test.dart suffix. Keep fixtures outside app assets. Domain imports Dart only. Data owns plugins, application coordinates repositories, presentation watches application state. Wire dependencies at ProviderScope. Keep database access out of widgets. Include setup, platform permissions, storage limits, tests, build commands, attribution and verification status in README.

## Existing workspace

Skip project creation here. The existing lib/app/app.dart, lib/core/decimal.dart and lib/features/ledger/domain/replay.dart are starting points. The last currently groups Trade, Position, Summary and ledger operations. Split only when needed and preserve tests. Existing tests include test/widget_test.dart and test/features/ledger/domain/replay_test.dart. Review [dependency baseline](DEPENDENCIES.md) before changing the manifest. Test data belongs under test/fixtures. For device tests use integration_test/ledger_test.dart, restore_test.dart and privacy_test.dart. Avoid empty files just to satisfy the outline.
