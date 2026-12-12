# Dependency baseline

Read from the existing manifest. Flutter stable 3.47.7, Dart 3.13.5, Android SDK 36 and Java 17 were observed in earlier setup. Exact application pins follow. Keep transitive resolution in pubspec.lock. SDK components flutter, flutter_localizations, flutter_test and integration_test follow the Flutter SDK. No code generation framework beyond Flutter localization is required.

| Package | Pin | Responsibility | Compatibility evidence to collect |
|---|---|---|---|
|intl|0.20.3|Localized dates and digit presentation|SDK localization resolution and exact large-number rendering|
|flutter_riverpod|3.5.0|State and injected dependencies|Provider disposal after restore|
|sqflite|2.4.7|Private SQLite|Foreign keys and transaction rollback on both targets|
|dio|5.11.1|Public GET transport|Bounded raw bytes, redirects restricted, timeout cancellation|
|go_router|18.2.0|Guarded routes|Cold start and back stack tests|
|fl_chart|1.3.2|Rendering only|Gaps and privacy tests|
|local_auth|3.0.3|System authentication|Native host, fallback and prompt lifecycle|
|image_picker|1.2.4|Camera and library|Denial and interrupted picker recovery|
|path_provider|2.1.6|Private files|Persistent locations after restart|
|flutter_secure_storage|11.2.0|Device lock policy|Device-only behavior and transfer exclusion|
|share_plus|13.3.1|Encrypted file handoff|Cancellation and recipient access|
|file_picker|13.6.1|Open and save|Bounded reads and provider cancellation|
|cryptography|2.9.0|KDF and authenticated encryption|Independent envelope vectors|
|url_launcher|6.3.3|Credit links|Static HTTPS allowlist only|
|flutter_lints|6.0.0|Development checks|Clean analysis|

For a future implementation session, restore with flutter pub get --enforce-lockfile then flutter gen-l10n. Inspect any unexpected manifest or lock diff. If incompatible, isolate one constraint, check the selected package's platform requirements and document the smallest compatible change. Verify Android minimum SDK, compile SDK, Gradle and iOS deployment target from resolved plugins before setting platform floors. Record actual Android and Apple build results independently. Dependency resolution alone cannot validate native behavior. No upgrades during planning.
