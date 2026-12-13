import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../support/profile_photo_cases.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  profilePhotoCases(
    databaseFactoryFfi,
    temporaryDirectory: () => Directory.systemTemp.createTemp('gold_photo_'),
    register: (name, body) => test(name, body),
  );
}
