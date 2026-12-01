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
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'app_database_v1_migration_test_',
    );
    await databaseFactory.setDatabasesPath(databaseDirectory.path);
  });

  tearDown(() async {
    await databaseDirectory.delete(recursive: true);
  });

  test('upgrades a real v1 schema to v3 and preserves user data', () async {
    final databasePath = p.join(
      databaseDirectory.path,
      'home_bulking_coach.db',
    );

    // This fixture mirrors the schema created by AppDatabase version 1
    // before the v2 migration was introduced (commit 653c9d4).
    final legacyDatabase = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(version: 1),
    );

    await legacyDatabase.execute('''
      CREATE TABLE user_profiles (
        id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        age INTEGER NOT NULL,
        height_cm REAL NOT NULL,
        current_weight_kg REAL NOT NULL,
        goal TEXT NOT NULL DEFAULT 'muscle_gain',
        experience_level TEXT NOT NULL DEFAULT 'beginner',
        preferred_duration_min INTEGER NOT NULL DEFAULT 45,
        preferred_days_per_week INTEGER NOT NULL DEFAULT 4,
        unit_preference TEXT NOT NULL DEFAULT 'metric',
        equipments TEXT NOT NULL,
        active_program_id TEXT NOT NULL DEFAULT 'upper_body_strength',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await legacyDatabase.execute('''
      CREATE TABLE workout_sessions (
        id TEXT PRIMARY KEY,
        program_id TEXT NOT NULL,
        program_day_id INTEGER NOT NULL,
        program_title TEXT NOT NULL,
        scheduled_date TEXT NOT NULL,
        started_at TEXT NOT NULL,
        ended_at TEXT,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        calories_burned INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        notes TEXT
      )
    ''');
    await legacyDatabase.execute('''
      CREATE TABLE workout_sets (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        exercise_id TEXT NOT NULL,
        set_number INTEGER NOT NULL,
        target_reps INTEGER,
        actual_reps INTEGER,
        target_load_kg REAL,
        actual_load_kg REAL,
        duration_seconds INTEGER,
        status TEXT NOT NULL,
        FOREIGN KEY (session_id)
          REFERENCES workout_sessions (id) ON DELETE CASCADE
      )
    ''');
    await legacyDatabase.execute('''
      CREATE TABLE body_measurements (
        id TEXT PRIMARY KEY,
        measurement_type TEXT NOT NULL DEFAULT 'weight',
        value REAL NOT NULL,
        unit TEXT NOT NULL DEFAULT 'kg',
        recorded_at TEXT NOT NULL
      )
    ''');
    await legacyDatabase.execute('''
      CREATE TABLE user_programs (
        id TEXT PRIMARY KEY,
        program_id TEXT NOT NULL,
        program_name TEXT NOT NULL,
        status TEXT NOT NULL,
        total_weeks INTEGER NOT NULL DEFAULT 8,
        days_per_week INTEGER NOT NULL DEFAULT 4,
        current_week INTEGER NOT NULL DEFAULT 3,
        current_day INTEGER NOT NULL DEFAULT 1,
        started_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');
    await legacyDatabase.execute('''
      CREATE TABLE user_settings (
        id TEXT PRIMARY KEY,
        gender TEXT NOT NULL DEFAULT 'Male',
        target_weight_kg REAL NOT NULL DEFAULT 65.0,
        training_intensity TEXT NOT NULL DEFAULT 'Moderate',
        workout_reminder INTEGER NOT NULL DEFAULT 1,
        reminder_time TEXT NOT NULL DEFAULT '08:00 PM',
        rest_day_reminder INTEGER NOT NULL DEFAULT 1,
        progress_checkin INTEGER NOT NULL DEFAULT 1,
        streak_reminder INTEGER NOT NULL DEFAULT 1,
        language TEXT NOT NULL DEFAULT 'English',
        theme TEXT NOT NULL DEFAULT 'Light',
        haptic_feedback INTEGER NOT NULL DEFAULT 1,
        sound_effects INTEGER NOT NULL DEFAULT 1,
        data_sync INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    const timestamp = '2026-10-01T08:00:00.000';
    await legacyDatabase.insert('user_profiles', {
      'id': 'default_user',
      'display_name': 'Legacy User',
      'age': 29,
      'height_cm': 172.5,
      'current_weight_kg': 68.4,
      'goal': 'muscle_gain',
      'experience_level': 'beginner',
      'preferred_duration_min': 45,
      'preferred_days_per_week': 4,
      'unit_preference': 'metric',
      'equipments': '["bodyweight"]',
      'active_program_id': 'upper_body_strength',
      'created_at': timestamp,
      'updated_at': timestamp,
    });
    await legacyDatabase.insert('workout_sessions', {
      'id': 'legacy_session_1',
      'program_id': 'upper_body_strength',
      'program_day_id': 2,
      'program_title': 'Upper Body',
      'scheduled_date': '2026-10-01',
      'started_at': timestamp,
      'ended_at': timestamp,
      'duration_seconds': 1800,
      'calories_burned': 120,
      'status': 'completed',
      'notes': 'Legacy workout note',
    });
    await legacyDatabase.insert('workout_sets', {
      'id': 'legacy_set_1',
      'session_id': 'legacy_session_1',
      'exercise_id': 'push_up',
      'set_number': 1,
      'target_reps': 12,
      'actual_reps': 10,
      'target_load_kg': 0,
      'actual_load_kg': 0,
      'duration_seconds': 45,
      'status': 'completed',
    });
    await legacyDatabase.insert('body_measurements', {
      'id': 'legacy_weight_1',
      'measurement_type': 'weight',
      'value': 68.4,
      'unit': 'kg',
      'recorded_at': timestamp,
    });
    await legacyDatabase.insert('user_programs', {
      'id': 'legacy_program_1',
      'program_id': 'upper_body_strength',
      'program_name': 'Upper Body Strength',
      'status': 'active',
      'total_weeks': 8,
      'days_per_week': 4,
      'current_week': 2,
      'current_day': 2,
      'started_at': timestamp,
    });
    await legacyDatabase.insert('user_settings', {
      'id': 'default_settings',
      'updated_at': timestamp,
    });
    await legacyDatabase.close();

    final database = await AppDatabase.instance.database;

    expect(database, isNotNull);
    expect(await database!.getVersion(), 3);

    final profiles = await database.query('user_profiles');
    expect(profiles, hasLength(1));
    expect(profiles.single['display_name'], 'Legacy User');
    expect(profiles.single['current_weight_kg'], 68.4);
    expect(profiles.single['gender'], 'male');
    expect(profiles.single['weekly_frequency'], 3);

    final sessions = await database.query('workout_sessions');
    expect(sessions, hasLength(1));
    expect(sessions.single['id'], 'legacy_session_1');
    expect(sessions.single['elapsed_seconds'], 0);
    expect(sessions.single['notes'], 'Legacy workout note');

    final sets = await database.query('workout_sets');
    expect(sets, hasLength(1));
    expect(sets.single['id'], 'legacy_set_1');
    expect(sets.single['actual_reps'], 10);
    expect(sets.single['rir'], 2);
    expect(sets.single['is_warmup'], 0);
    expect(sets.single['data_source'], 'manual');

    final measurements = await database.query('body_measurements');
    expect(measurements, hasLength(1));
    expect(measurements.single['value'], 68.4);

    final programs = await database.query('user_programs');
    expect(programs, hasLength(1));
    expect(programs.single['id'], 'legacy_program_1');

    final exerciseColumns = await database.rawQuery(
      'PRAGMA table_info(exercises)',
    );
    expect(
      exerciseColumns.any((column) => column['name'] == 'thumbnail_url'),
      isTrue,
    );

    final progressionCount = Sqflite.firstIntValue(
      await database.rawQuery(
        'SELECT COUNT(*) FROM exercise_progressions',
      ),
    );
    expect(progressionCount, 9);

    await database.close();
  });
}
