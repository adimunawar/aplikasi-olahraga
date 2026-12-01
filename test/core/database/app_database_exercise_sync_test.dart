import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:workout_app/core/database/app_database.dart';
import 'package:workout_app/core/database/models/dynamic_program_entity.dart';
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
      'app_database_exercise_sync_test_',
    );
    await databaseFactory.setDatabasesPath(databaseDirectory.path);
  });

  tearDown(() async {
    final database = await AppDatabase.instance.database;
    await database?.close();
    await databaseDirectory.delete(recursive: true);
  });

  test(
    'refreshing an existing exercise preserves generated program relations',
    () async {
      final database = await AppDatabase.instance.database;
      expect(database, isNotNull);

      // Exercise the declared constraints even if the platform connection
      // does not enable SQLite foreign keys by default.
      await database!.execute('PRAGMA foreign_keys = ON');
      final foreignKeys = await database.rawQuery('PRAGMA foreign_keys');
      expect(foreignKeys.single.values.single, 1);

      final now = DateTime.utc(2026, 12, 1);
      ExerciseEntity exercise({required String name}) => ExerciseEntity(
        id: 'push_up',
        nameId: name,
        nameEn: name,
        category: 'push',
        primaryMusclesJson: '[]',
        stabilizerMusclesJson: '[]',
        stepsIdJson: '[]',
        stepsEnJson: '[]',
        createdAt: now,
        updatedAt: now,
      );

      await AppDatabase.instance.insertExercises([exercise(name: 'Push Up')]);

      final program = TrainingProgramEntity(
        id: 'generated_program_1',
        userId: 'default_user',
        name: 'Personal Bulking Program',
        startDate: now,
        endDate: now.add(const Duration(days: 28)),
        createdAt: now,
        updatedAt: now,
      );
      await database.insert('training_programs', program.toMap());

      final session = ProgramSessionEntity(
        id: 'generated_session_1',
        programId: program.id,
        dayNumber: 1,
        name: 'Full Body A',
        createdAt: now,
      );
      await database.insert('program_sessions', session.toMap());

      final prescription = ProgramExerciseEntity(
        id: 'generated_exercise_1',
        programSessionId: session.id,
        exerciseId: 'push_up',
        sortOrder: 1,
      );
      await database.insert('program_exercises', prescription.toMap());

      await AppDatabase.instance.insertExercises([
        exercise(name: 'Push Up Updated'),
      ]);

      final storedExercise = await database.query(
        'exercises',
        where: 'id = ?',
        whereArgs: ['push_up'],
      );
      final storedPrescription = await database.query(
        'program_exercises',
        where: 'id = ?',
        whereArgs: [prescription.id],
      );

      expect(storedExercise, hasLength(1));
      expect(storedExercise.single['name_en'], 'Push Up Updated');
      expect(storedPrescription, hasLength(1));
      expect(storedPrescription.single['exercise_id'], 'push_up');

      final customExercise = ExerciseEntity(
        id: 'custom_push_up',
        nameId: 'Latihan Pribadi',
        nameEn: 'Personal Push Up',
        category: 'push',
        primaryMusclesJson: '[]',
        stabilizerMusclesJson: '[]',
        stepsIdJson: '[]',
        stepsEnJson: '[]',
        isCustom: true,
        createdByUserId: 'another_local_user',
        createdAt: now,
        updatedAt: now,
      );
      await AppDatabase.instance.insertExercises([customExercise]);

      final catalogExercise = ExerciseEntity(
        id: 'custom_push_up',
        nameId: 'Catalog Push Up',
        nameEn: 'Catalog Push Up',
        category: 'push',
        primaryMusclesJson: '[]',
        stabilizerMusclesJson: '[]',
        stepsIdJson: '[]',
        stepsEnJson: '[]',
        createdAt: now,
        updatedAt: now,
      );
      await AppDatabase.instance.insertExercises([catalogExercise]);

      final storedCustomExercise = await database.query(
        'exercises',
        where: 'id = ?',
        whereArgs: ['custom_push_up'],
      );
      expect(storedCustomExercise.single['name_en'], 'Personal Push Up');
      expect(
        storedCustomExercise.single['created_by_user_id'],
        'another_local_user',
      );

      // Ownership must also be respected for non-custom rows that carry
      // a user owner, not only rows marked as custom.
      final userOwnedExercise = ExerciseEntity(
        id: 'user_owned_push_up',
        nameId: 'Latihan User',
        nameEn: 'User Owned Push Up',
        category: 'push',
        primaryMusclesJson: '[]',
        stabilizerMusclesJson: '[]',
        stepsIdJson: '[]',
        stepsEnJson: '[]',
        createdByUserId: 'another_local_user',
        createdAt: now,
        updatedAt: now,
      );
      await AppDatabase.instance.insertExercises([userOwnedExercise]);

      final conflictingCatalogExercise = ExerciseEntity(
        id: 'user_owned_push_up',
        nameId: 'Catalog Exercise',
        nameEn: 'Catalog Exercise',
        category: 'push',
        primaryMusclesJson: '[]',
        stabilizerMusclesJson: '[]',
        stepsIdJson: '[]',
        stepsEnJson: '[]',
        createdAt: now,
        updatedAt: now,
      );
      await AppDatabase.instance.insertExercises([conflictingCatalogExercise]);

      final storedUserOwnedExercise = await database.query(
        'exercises',
        where: 'id = ?',
        whereArgs: ['user_owned_push_up'],
      );
      expect(storedUserOwnedExercise.single['name_en'], 'User Owned Push Up');
      expect(
        storedUserOwnedExercise.single['created_by_user_id'],
        'another_local_user',
      );
    },
  );
}
