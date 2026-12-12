import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/persistence_cases.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  persistenceCases(
    databaseFactory,
    register: (description, body) {
      testWidgets(description, (tester) async {
        await tester.runAsync(body);
      });
    },
  );
}
