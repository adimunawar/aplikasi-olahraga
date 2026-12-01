import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:workout_app/core/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory databaseDirectory;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'app_database_migration_test_',
    );
    await setDatabasesPath(databaseDirectory.path);
  });

  tearDown(() async {
    final database = await AppDatabase.instance.database;
    await database?.close();
    await databaseDirectory.delete(recursive: true);
  });

  test('upgrades v2 database to v3 without losing exercise data', () async {
    final databasePath = p.join(
      databaseDirectory.path,
      'home_bulking_coach.db',
    );
    final legacyDatabase = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE exercises (
              id TEXT PRIMARY KEY,
              name_en TEXT NOT NULL
            )
          ''');
          await db.insert('exercises', {
            'id': 'push_up',
            'name_en': 'Push Up',
          });
        },
      ),
    );
    await legacyDatabase.close();

    final database = await AppDatabase.instance.database;

    expect(database, isNotNull);
    expect(await database!.getVersion(), AppDatabase.currentDatabaseVersion);

    final columns = await database.rawQuery('PRAGMA table_info(exercises)');
    expect(
      columns.any((column) => column['name'] == 'thumbnail_url'),
      isTrue,
    );

    final exercises = await database.query('exercises');
    expect(exercises, hasLength(1));
    expect(exercises.single['id'], 'push_up');
    expect(exercises.single['name_en'], 'Push Up');
  });
}
