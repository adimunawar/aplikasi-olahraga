import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/models/dynamic_program_entity.dart';
import '../../../exercises/data/datasources/exercise_local_datasource.dart';
import '../../../exercises/data/repositories/exercise_repository_impl.dart';
import '../../data/repositories/programs_repository_impl.dart';
import '../../domain/models/workout_program.dart';
import '../../domain/repositories/programs_repository.dart';
import '../../domain/services/dynamic_program_generator.dart';
import 'program_detail_state.dart';

final programDetailRepositoryProvider = Provider<ProgramsRepository>((ref) {
  return ProgramsRepositoryImpl(database: AppDatabase.instance);
});

/// Provider family for ProgramDetailController scoped by programId.
final programDetailControllerProvider = StateNotifierProvider.autoDispose
    .family<ProgramDetailController, ProgramDetailState, String>((
      ref,
      programId,
    ) {
      return ProgramDetailController(
        programId: programId,
        database: AppDatabase.instance,
        repository: ref.watch(programDetailRepositoryProvider),
      );
    });

class ProgramDetailController extends StateNotifier<ProgramDetailState> {
  final String programId;
  final AppDatabase database;
  final ProgramsRepository repository;
  final Future<String?> Function()? loadActiveProgramIdOverride;
  final Future<bool> Function()? hasPendingSessionOverride;
  final Future<void> Function(WorkoutProgram program)? activateProgramOverride;

  ProgramDetailController({
    required this.programId,
    required this.database,
    required this.repository,
    this.loadActiveProgramIdOverride,
    this.hasPendingSessionOverride,
    this.activateProgramOverride,
  }) : super(const ProgramDetailState(isLoading: true)) {
    loadProgram();
  }

  Future<void> loadProgram() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final program = await repository.fetchProgramById(programId);
      if (program == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Program not found. Please check your connection.',
        );
        return;
      }

      final activeProgramId = loadActiveProgramIdOverride != null
          ? await loadActiveProgramIdOverride!()
          : await database.getActiveProgramId();
      final hasPendingSession = hasPendingSessionOverride != null
          ? await hasPendingSessionOverride!()
          : (await database.getActiveSession()) != null;

      state = state.copyWith(
        program: program,
        resetSelectedWeek: true,
        isLoading: false,
        isCurrentActive: activeProgramId == program.id,
        hasPendingWorkoutSession: hasPendingSession,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void selectWeek(int week) {
    final program = state.program;
    if (program == null) return;
    if (week < 1 || week > program.totalWeeks) return;
    state = state.copyWith(selectedWeek: week);
  }

  /// Activates this program as the user's single active program,
  /// archiving the previous program and closing any pending in-progress session.
  Future<bool> startProgram() async {
    final program = state.program;
    if (program == null) return false;

    state = state.copyWith(isStartingProgram: true, errorMessage: null);
    try {
      if (activateProgramOverride != null) {
        await activateProgramOverride!(program);
        state = state.copyWith(
          isStartingProgram: false,
          isCurrentActive: true,
          hasPendingWorkoutSession: false,
        );
        return true;
      }

      // 1. Close any in-progress session from a previous program (keeps completed history).
      await database.abandonActiveWorkoutSessions();

      // 2. Update user profile preferences to match the selected program.
      final profile = await database.getUserProfile();
      String mappedGoal = profile.goal;
      if (program.id.contains('strength')) {
        mappedGoal = 'strength';
      } else if (program.id.contains('fat_loss')) {
        mappedGoal = 'fat_loss';
      } else {
        mappedGoal = 'muscle_gain';
      }

      final updatedProfile = profile.copyWith(
        goal: mappedGoal,
        weeklyFrequency: program.daysPerWeek,
      );
      await database.saveUserProfile(updatedProfile);

      // 3. Generate and save the active program & sessions into SQLite.
      final catalog = await ExerciseRepositoryImpl(
        ExerciseLocalDatasource(db: database),
      ).getExercises();
      final startingPushId = updatedProfile.experienceLevel == 'advanced'
          ? 'diamond_push_up'
          : updatedProfile.experienceLevel == 'intermediate'
          ? 'push_up'
          : 'knee_push_up';

      final generated = const DynamicProgramGenerator().generate(
        userProfile: updatedProfile,
        catalogExercises: catalog,
        startingPushExerciseId: startingPushId,
      );

      final syncedProgram = TrainingProgramEntity(
        id: generated.program.id,
        userId: generated.program.userId,
        name: program.title.en,
        status: generated.program.status,
        startDate: generated.program.startDate,
        endDate: generated.program.startDate.add(
          Duration(days: program.totalWeeks * 7),
        ),
        weeklyFrequency: program.daysPerWeek,
        targetDurationMinutes: generated.program.targetDurationMinutes,
        createdAt: generated.program.createdAt,
        updatedAt: generated.program.updatedAt,
      );

      await database.saveDynamicProgram(
        program: syncedProgram,
        sessions: generated.sessions,
      );
      await database.setActiveProgramId(program.id);

      state = state.copyWith(
        isStartingProgram: false,
        isCurrentActive: true,
        hasPendingWorkoutSession: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isStartingProgram: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }
}
