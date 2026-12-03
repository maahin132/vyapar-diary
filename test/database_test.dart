
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:vyapar_diary/database/database_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows) {
    test(
      'SQLite database test runs on Android device',
      () {},
      skip: 'Windows Application Control blocks sqlite3.dll',
    );
    return;
  }

  setUpAll(() {
    sqfliteFfiInit();
    sqflite.databaseFactory = databaseFactoryFfi;
  });

  test('Insert and retrieve account', () async {
    final dbHelper = DatabaseHelper.instance;

    final id = await dbHelper.insertAccount(
      name: 'Test Customer',
      type: 'customer',
      phone: '9876543210',
    );

    final accounts = await dbHelper.getAccounts();

    expect(id, greaterThan(0));
    expect(
      accounts.any((account) => account['name'] == 'Test Customer'),
      isTrue,
    );
  });
}
