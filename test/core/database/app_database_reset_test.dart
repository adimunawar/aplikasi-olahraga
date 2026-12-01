import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:workout_app/core/database/app_database.dart';
import 'package:workout_app/core/database/database_tables.dart';
import 'package:workout_app/core/database/models/exercise_entity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory databaseDirectory;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'app_database_reset_test_',
    );
    await databaseFactory.setDatabasesPath(databaseDirectory.path);
  });

  tearDown(() async {
    final database = await AppDatabase.instance.database;
    await database?.close();
    await databaseDirectory.delete(recursive: true);
  });

  test(
    'clearAllLocalData resets guest data without recreating the root user',
    () async {
      final appDatabase = AppDatabase.instance;
      final database = await appDatabase.database;
      expect(database, isNotNull);
      final db = database!;

      final now = DateTime.utc(2026, 12, 1);
      final profile = await appDatabase.getUserProfile();
      await appDatabase.saveUserProfile(
        profile.copyWith(displayName: 'Test User', updatedAt: now),
      );

      await appDatabase.insertExercises([
        ExerciseEntity(
          id: 'test_push_up',
          nameId: 'Push Up',
          nameEn: 'Push Up',
          category: 'push',
          primaryMusclesJson: '[]',
          stabilizerMusclesJson: '[]',
          stepsIdJson: '[]',
          stepsEnJson: '[]',
          createdAt: now,
          updatedAt: now,
        ),
      ]);

      await appDatabase.clearAllLocalData();

      final users = await db.query(
        DatabaseTables.users,
        where: 'id = ?',
        whereArgs: ['default_user'],
      );
      final profiles = await db.query(DatabaseTables.userProfiles);
      final settings = await db.query(DatabaseTables.userSettings);
      final programs = await db.query(DatabaseTables.trainingPrograms);
      final exercises = await db.query(DatabaseTables.exercises);

      expect(users, hasLength(1));
      expect(profiles, hasLength(1));
      expect(profiles.single['display_name'], '');
      expect(settings, hasLength(1));
      expect(programs, isEmpty);
      expect(exercises, hasLength(1));
      expect(exercises.single['id'], 'test_push_up');
    },
  );
}
