import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../support/persistence_cases.dart';

void main() {
  sqfliteFfiInit();
  persistenceCases(databaseFactoryFfi);
}
