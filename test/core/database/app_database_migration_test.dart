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

  test(
    'failed migration is surfaced and can be retried without data loss',
    () async {
      final databasePath = p.join(
        databaseDirectory.path,
        'home_bulking_coach.db',
      );

      // Simulate a damaged v2 schema: the exercises table required by v3 is
      // missing. The failed upgrade must not be hidden by the in-memory fallback.
      final legacyDatabase = await databaseFactory.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(version: 2),
      );
      await legacyDatabase.close();

      await expectLater(
        AppDatabase.instance.database,
        throwsA(isA<DatabaseMigrationException>()),
      );

      // The failed upgrade must leave the stored schema version unchanged.
      final databaseAfterFailure = await databaseFactory.openDatabase(
        databasePath,
      );
      expect(await databaseAfterFailure.getVersion(), 2);

      // Repair the missing legacy table, then retry the same upgrade.
      await databaseAfterFailure.execute('''
        CREATE TABLE exercises (
          id TEXT PRIMARY KEY,
          name_en TEXT NOT NULL
        )
      ''');
      await databaseAfterFailure.insert('exercises', {
        'id': 'push_up',
        'name_en': 'Push Up',
      });
      await databaseAfterFailure.close();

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
    },
  );
}
