import 'package:flutter_test/flutter_test.dart';
import 'package:workout_app/core/database/app_database.dart';
import 'package:workout_app/core/database/models/dynamic_program_entity.dart';
import 'package:workout_app/core/database/models/user_profile_entity.dart';
import 'package:workout_app/features/program/data/datasources/programs_supabase_datasource.dart';
import 'package:workout_app/features/program/data/repositories/programs_repository_impl.dart';
import 'package:workout_app/features/program/domain/models/workout_program.dart';

class _FakeRemoteDatasource extends ProgramsSupabaseDatasource {
  const _FakeRemoteDatasource();

  @override
  Future<List<WorkoutProgram>> fetchAllPrograms() async => const [];

  @override
  Future<WorkoutProgram?> fetchProgramById(String programId) async => null;
}

class _FakeAppDatabase implements AppDatabase {
  final UserProfileEntity profile;
  final TrainingProgramEntity? activeProgram;
  final List<ProgramSessionEntity> sessions;

  _FakeAppDatabase({
    required this.profile,
    required this.activeProgram,
    required this.sessions,
  });

  @override
  Future<UserProfileEntity> getUserProfile() async => profile;

  @override
  Future<TrainingProgramEntity?> getActiveTrainingProgram(
    String userId,
  ) async => activeProgram;

  @override
  Future<List<ProgramSessionEntity>> getProgramSessions(
    String programId,
  ) async => sessions;

  @override
  Future<ProgramSessionDetail?> getProgramSessionDetail(
    String sessionId,
  ) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserProfileEntity _sampleProfile({int targetTimeframeWeeks = 12}) {
  final now = DateTime(2026, 1, 1);
  return UserProfileEntity(
    id: 'user_1',
    displayName: 'Test User',
    age: 25,
    heightCm: 175,
    currentWeightKg: 70,
    targetWeightKg: 75,
    goal: 'build_muscle',
    experienceLevel: 'intermediate',
    preferredDaysPerWeek: 4,
    weeklyFrequency: 4,
    preferredDurationMin: 45,
    equipments: const ['bodyweight'],
    availableDays: const ['monday', 'tuesday', 'thursday', 'friday'],
    targetTimeframeWeeks: targetTimeframeWeeks,
    createdAt: now,
    updatedAt: now,
  );
}

TrainingProgramEntity _sampleLocalProgram({DateTime? endDate}) {
  final start = DateTime(2026, 1, 1);
  return TrainingProgramEntity(
    id: 'prog_local_1',
    userId: 'user_1',
    name: 'Full Body 12W',
    weeklyFrequency: 4,
    targetDurationMinutes: 45,
    startDate: start,
    endDate: endDate,
    status: 'active',
    createdAt: start,
    updatedAt: start,
  );
}

ProgramSessionEntity _session(int dayNumber, String name) {
  return ProgramSessionEntity(
    id: 'sess_$dayNumber',
    programId: 'prog_local_1',
    dayNumber: dayNumber,
    name: name,
    targetDurationMinutes: 45,
    focusLabel: 'Strength',
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('ProgramsRepositoryImpl local database mapping', () {
    test('uses profile.targetTimeframeWeeks and expands 1-week template across all weeks', () async {
      final db = _FakeAppDatabase(
        profile: _sampleProfile(targetTimeframeWeeks: 12),
        activeProgram: _sampleLocalProgram(endDate: null),
        sessions: [
          _session(1, 'Upper Push'),
          _session(2, 'Lower Body'),
          _session(3, 'Upper Pull'),
          _session(4, 'Full Body'),
        ],
      );

      final repo = ProgramsRepositoryImpl(
        remoteDatasource: const _FakeRemoteDatasource(),
        database: db,
      );

      final program = await repo.fetchProgramById('prog_local_1');

      expect(program, isNotNull);
      expect(program!.totalWeeks, 12);
      expect(program.weeks.length, 12);
      for (var i = 0; i < 12; i++) {
        final week = program.weeks[i];
        expect(week.weekNumber, i + 1);
        expect(week.days.length, 4);
        expect(week.days.every((d) => d.week == i + 1), isTrue);
      }
    });

    test(
      'preserves explicit multi-week sessions without duplicating week 1',
      () async {
        final db = _FakeAppDatabase(
          profile: _sampleProfile(targetTimeframeWeeks: 4),
          activeProgram: _sampleLocalProgram(endDate: null),
          sessions: [_session(1, 'Week 1 Day 1'), _session(8, 'Week 2 Day 1')],
        );

        final repo = ProgramsRepositoryImpl(
          remoteDatasource: const _FakeRemoteDatasource(),
          database: db,
        );

        final program = await repo.fetchProgramById('prog_local_1');

        expect(program, isNotNull);
        expect(program!.weeks.length, 4);
        expect(program.weeks[0].days.map((d) => d.title), ['Week 1 Day 1']);
        expect(program.weeks[1].days.map((d) => d.title), ['Week 2 Day 1']);
        expect(program.weeks[2].days, isEmpty);
        expect(program.weeks[3].days, isEmpty);
      },
    );
  });
}
