import '../../../../core/database/app_database.dart';
import '../../../exercises/domain/models/exercise.dart';
import '../../domain/models/program_day.dart';
import '../../domain/models/workout_program.dart';
import '../../domain/repositories/programs_repository.dart';
import '../../domain/services/dynamic_program_generator.dart';
import '../datasources/programs_supabase_datasource.dart';

/// Implementasi ProgramsRepository dengan strategi Offline-First (Supabase + SQLite Cache).
class ProgramsRepositoryImpl implements ProgramsRepository {
  final ProgramsSupabaseDatasource remoteDatasource;
  final AppDatabase database;

  static final Map<String, WorkoutProgram> _catalogCache = {};

  const ProgramsRepositoryImpl({
    this.remoteDatasource = const ProgramsSupabaseDatasource(),
    required this.database,
  });

  @override
  List<WorkoutProgram> getAllPrograms() {
    return _catalogCache.values.toList(growable: false);
  }

  @override
  WorkoutProgram? getProgramById(String id) => _catalogCache[id];

  @override
  Future<List<WorkoutProgram>> fetchAllProgramsFromRemote() async {
    final remote = await remoteDatasource.fetchAllPrograms();
    if (remote.isNotEmpty) {
      for (final program in remote) {
        _catalogCache[program.id] = program;
      }
      return remote;
    }
    return getAllPrograms();
  }

  @override
  Future<WorkoutProgram?> fetchProgramById(String id) async {
    final remote = await remoteDatasource.fetchProgramById(id);
    if (remote != null) {
      _catalogCache[remote.id] = remote;
      return remote;
    }

    final cached = _catalogCache[id];
    if (cached != null) return cached;

    return _loadFromLocalDatabase(id);
  }

  Future<WorkoutProgram?> _loadFromLocalDatabase(String id) async {
    final profile = await database.getUserProfile();
    final localProgram = await database.getActiveTrainingProgram(profile.id);
    if (localProgram == null) return null;
    if (id.isNotEmpty && localProgram.id != id) return null;

    final sessions = await database.getProgramSessions(localProgram.id);
    final configuredWeeks = profile.targetTimeframeWeeks;
    final totalWeeks = configuredWeeks > 0
        ? configuredWeeks
        : (localProgram.endDate != null ? localProgram.durationWeeks : 8);
    final weekBuckets = <int, List<ProgramDay>>{};

    for (final session in sessions) {
      final weekNum = (((session.dayNumber - 1) ~/ 7) + 1).clamp(1, totalWeeks);
      final detail = await database.getProgramSessionDetail(session.id);
      final items = (detail?.exercises ?? const [])
          .map(
            (e) => WorkoutItem(
              exerciseId: e.exercise.id,
              sets: e.prescription.targetSets,
              reps: e.prescription.minReps,
              restSeconds: e.prescription.restSeconds,
              isMain: e.prescription.stage == 'main',
              stage: e.prescription.stage,
            ),
          )
          .toList();

      final isRest = items.isEmpty && session.targetDurationMinutes == 0;

      weekBuckets
          .putIfAbsent(weekNum, () => [])
          .add(
            ProgramDay(
              day: ((session.dayNumber - 1) % 7) + 1,
              week: weekNum,
              type: isRest ? WorkoutTypeCode.r : WorkoutTypeCode.f,
              title: session.name,
              focus: session.focusLabel,
              estimatedDurationMinutes: session.targetDurationMinutes,
              isRest: isRest,
              isRetestMilestone: weekNum == totalWeeks,
              items: items,
            ),
          );
    }

    final isWeeklyTemplate =
        weekBuckets.length == 1 && weekBuckets.containsKey(1);

    final weeks = List.generate(totalWeeks, (index) {
      final weekNumber = index + 1;
      final weekDays = isWeeklyTemplate
          ? weekBuckets[1]!
                .map(
                  (d) => ProgramDay(
                    day: d.day,
                    week: weekNumber,
                    type: d.type,
                    focus: d.focus,
                    estimatedDurationMinutes: d.estimatedDurationMinutes,
                    isRest: d.isRest,
                    isRetestMilestone: weekNumber == totalWeeks,
                    title: d.title,
                    thumbnailAsset: d.thumbnailAsset,
                    items: d.items,
                  ),
                )
                .toList()
          : (weekBuckets[weekNumber] ?? const []);
      return ProgramWeek(
        weekNumber: weekNumber,
        title: DynamicProgramGenerator.weekPhaseTitle(weekNumber, totalWeeks),
        days: weekDays,
      );
    });

    final category = _mapGoalToCategory(profile.goal);
    final difficulty = _mapLevelToDifficulty(profile.experienceLevel);

    return WorkoutProgram(
      id: localProgram.id,
      title: LocalizedString(id: localProgram.name, en: localProgram.name),
      description: LocalizedString(
        id: 'Program latihan ${localProgram.weeklyFrequency} hari/minggu yang disesuaikan dengan profil kamu.',
        en: 'Personalized ${localProgram.weeklyFrequency}-day/week training program tailored to your profile.',
      ),
      category: category,
      difficulty: difficulty,
      totalWeeks: totalWeeks,
      daysPerWeek: localProgram.weeklyFrequency,
      bannerAsset: 'assets/images/coach_hero.png',
      coachPoseAsset: 'assets/images/coach_crossed_arms.png',
      weeks: weeks,
    );
  }

  ProgramCategory _mapGoalToCategory(String goal) {
    if (goal.contains('fat_loss')) return ProgramCategory.fatLoss;
    if (goal.contains('strength')) return ProgramCategory.strength;
    return ProgramCategory.bulking;
  }

  ProgramDifficulty _mapLevelToDifficulty(String level) {
    if (level == 'advanced') return ProgramDifficulty.advanced;
    if (level == 'intermediate') return ProgramDifficulty.intermediate;
    return ProgramDifficulty.beginner;
  }

  @override
  Future<bool> hasActiveProgram() async {
    final activeId = await database.getActiveProgramId();
    return activeId.trim().isNotEmpty;
  }

  @override
  Future<WorkoutProgram?> getActiveProgram() async {
    final activeId = await database.getActiveProgramId();
    if (activeId.trim().isNotEmpty) {
      final found = await fetchProgramById(activeId);
      if (found != null) return found;
    }
    return _loadFromLocalDatabase('');
  }

  @override
  Future<void> setActiveProgram(String programId) async {
    await database.setActiveProgramId(programId);
  }
}
