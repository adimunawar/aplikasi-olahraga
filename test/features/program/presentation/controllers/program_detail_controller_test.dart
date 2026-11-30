import 'package:flutter_test/flutter_test.dart';
import 'package:workout_app/core/database/app_database.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/models/program_day.dart';
import 'package:workout_app/features/program/domain/models/workout_program.dart';
import 'package:workout_app/features/program/domain/repositories/programs_repository.dart';
import 'package:workout_app/features/program/presentation/controllers/program_detail_controller.dart';

class _FakeProgramsRepository implements ProgramsRepository {
  final WorkoutProgram? program;

  const _FakeProgramsRepository({this.program});

  @override
  Future<List<WorkoutProgram>> fetchAllProgramsFromRemote() async =>
      program != null ? [program!] : const [];

  @override
  Future<WorkoutProgram?> fetchProgramById(String id) async => program;

  @override
  Future<WorkoutProgram?> getActiveProgram() async => program;

  @override
  List<WorkoutProgram> getAllPrograms() =>
      program != null ? [program!] : const [];

  @override
  WorkoutProgram? getProgramById(String id) => program;

  @override
  Future<bool> hasActiveProgram() async => program != null;

  @override
  Future<void> setActiveProgram(String programId) async {}
}

WorkoutProgram _sampleProgram() {
  return WorkoutProgram(
    id: 'upper_body_strength',
    title: const LocalizedString(
      id: 'Upper Body Strength',
      en: 'Upper Body Strength',
    ),
    description: const LocalizedString(
      id: 'Latihan kekuatan tubuh bagian atas.',
      en: 'Build stronger chest, back and arms.',
    ),
    category: ProgramCategory.bulking,
    difficulty: ProgramDifficulty.beginner,
    totalWeeks: 8,
    daysPerWeek: 4,
    bannerAsset: 'assets/images/coach_hero.png',
    coachPoseAsset: 'assets/images/coach_crossed_arms.png',
    weeks: const [
      ProgramWeek(
        weekNumber: 1,
        title: 'Foundation',
        days: [
          ProgramDay(
            day: 1,
            week: 1,
            type: WorkoutTypeCode.p,
            title: 'Upper Push',
            focus: 'Chest • Triceps',
            estimatedDurationMinutes: 30,
            isRest: false,
            isRetestMilestone: false,
            items: [WorkoutItem(exerciseId: 'push_up', sets: 3, reps: 12)],
          ),
        ],
      ),
      ProgramWeek(weekNumber: 2, title: 'Endurance', days: []),
    ],
  );
}

void main() {
  group('ProgramDetailController', () {
    test('loads requested program from repository', () async {
      final sample = _sampleProgram();

      final controller = ProgramDetailController(
        programId: sample.id,
        database: AppDatabase.instance,
        repository: _FakeProgramsRepository(program: sample),
        loadActiveProgramIdOverride: () async => null,
        hasPendingSessionOverride: () async => false,
      );

      await Future<void>.delayed(Duration.zero);

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.program?.id, sample.id);
      expect(controller.state.selectedWeek, 1);
      expect(controller.state.errorMessage, isNull);
    });

    test('resets selectedWeek to 1 when the program is reloaded', () async {
      final sample = _sampleProgram();

      final controller = ProgramDetailController(
        programId: sample.id,
        database: AppDatabase.instance,
        repository: _FakeProgramsRepository(program: sample),
        loadActiveProgramIdOverride: () async => null,
        hasPendingSessionOverride: () async => false,
      );

      await Future<void>.delayed(Duration.zero);
      controller.selectWeek(2);
      expect(controller.state.selectedWeek, 2);

      await controller.loadProgram();

      expect(controller.state.selectedWeek, 1);
      expect(
        controller.state.selectedWeek,
        lessThanOrEqualTo(controller.state.program!.totalWeeks),
      );
    });

    test('sets errorMessage when repository returns null', () async {
      final controller = ProgramDetailController(
        programId: 'missing_id',
        database: AppDatabase.instance,
        repository: const _FakeProgramsRepository(program: null),
        loadActiveProgramIdOverride: () async => null,
        hasPendingSessionOverride: () async => false,
      );

      await Future<void>.delayed(Duration.zero);

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.program, isNull);
      expect(controller.state.errorMessage, isNotNull);
    });

    test('selectWeek updates selectedWeek within valid bounds', () async {
      final sample = _sampleProgram();

      final controller = ProgramDetailController(
        programId: sample.id,
        database: AppDatabase.instance,
        repository: _FakeProgramsRepository(program: sample),
        loadActiveProgramIdOverride: () async => null,
        hasPendingSessionOverride: () async => false,
      );

      await Future<void>.delayed(Duration.zero);

      controller.selectWeek(0);
      expect(controller.state.selectedWeek, 1);

      controller.selectWeek(2);
      expect(controller.state.selectedWeek, 2);

      controller.selectWeek(sample.totalWeeks + 1);
      expect(controller.state.selectedWeek, 2);
    });

    test('startProgram marks program active on success', () async {
      final sample = _sampleProgram();
      String? activatedId;

      final controller = ProgramDetailController(
        programId: sample.id,
        database: AppDatabase.instance,
        repository: _FakeProgramsRepository(program: sample),
        loadActiveProgramIdOverride: () async => null,
        hasPendingSessionOverride: () async => true,
        activateProgramOverride: (program) async {
          activatedId = program.id;
        },
      );

      await Future<void>.delayed(Duration.zero);
      final result = await controller.startProgram();

      expect(result, isTrue);
      expect(activatedId, sample.id);
      expect(controller.state.isStartingProgram, isFalse);
      expect(controller.state.isCurrentActive, isTrue);
      expect(controller.state.hasPendingWorkoutSession, isFalse);
      expect(controller.state.errorMessage, isNull);
    });

    test(
      'startProgram resets loading and sets errorMessage on failure',
      () async {
        final sample = _sampleProgram();

        final controller = ProgramDetailController(
          programId: sample.id,
          database: AppDatabase.instance,
          repository: _FakeProgramsRepository(program: sample),
          loadActiveProgramIdOverride: () async => null,
          hasPendingSessionOverride: () async => false,
          activateProgramOverride: (_) async {
            throw Exception('activation failed');
          },
        );

        await Future<void>.delayed(Duration.zero);
        final result = await controller.startProgram();

        expect(result, isFalse);
        expect(controller.state.isStartingProgram, isFalse);
        expect(controller.state.isCurrentActive, isFalse);
        expect(controller.state.errorMessage, contains('activation failed'));
      },
    );
  });
}
