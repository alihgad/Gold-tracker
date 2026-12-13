import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/profile_photo_cases.dart';
import 'ledger_relaunch_seed_test.dart'
    show relaunchDatabasePath, seedLedgerRelaunch;
import 'ledger_relaunch_verify_test.dart' show verifyLedgerRelaunch;

// Run twice with an Android force-stop between launches of the same APK.
// This entrypoint verifies process persistence without VM-service forwarding.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  debugPrintSynchronously('GOLD_MOBILE_BOOT');
  final verify = await File(await relaunchDatabasePath()).exists();
  final profileDirectory = Directory(
    '${(await getApplicationSupportDirectory()).path}/t21_process_probe',
  );
  if (!verify) {
    await seedLedgerRelaunch();
    await profilePhotoProcessProbe(
      databaseFactory,
      profileDirectory,
      seed: true,
    );
    debugPrint('GOLD_MOBILE_SEED_OK');
    return;
  }

  await verifyLedgerRelaunch();
  await profilePhotoProcessProbe(
    databaseFactory,
    profileDirectory,
    seed: false,
  );
  debugPrint('GOLD_T21_RELAUNCH_OK');
  debugPrint('GOLD_MOBILE_VERIFY_OK');
}
