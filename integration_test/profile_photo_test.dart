import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/profile_photo_cases.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  profilePhotoCases(
    databaseFactory,
    temporaryDirectory: () async =>
        (await getApplicationSupportDirectory()).createTemp('gold_photo_test_'),
    register: (name, body) => testWidgets(name, (tester) async {
      await tester.runAsync(body);
    }),
  );
}
