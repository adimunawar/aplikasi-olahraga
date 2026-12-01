import '../../../../core/database/models/dynamic_program_entity.dart';
import '../../../../core/database/models/user_profile_entity.dart';
import '../../../exercises/domain/models/exercise.dart';

/// Hasil program latihan yang di-generate secara personal & adaptif
class GeneratedProgramResult {
  final TrainingProgramEntity program;
  final List<ProgramSessionDetail> sessions;

  const GeneratedProgramResult({required this.program, required this.sessions});
}

/// DynamicProgramGenerator:
/// Domain Service murni (Pure Dart) tanpa ketergantungan UI atau Database.
/// Menghasilkan program latihan terstruktur (Full Body A/B/C atau N-Days)
/// berdasarkan profil, ketersediaan hari, durasi, alat, dan baseline push-up user.
class DynamicProgramGenerator {
  const DynamicProgramGenerator();

  static const List<String> _pushProgressionLadder = [
    'wall_push_up',
    'incline_push_up',
    'knee_push_up',
    'push_up',
    'diamond_push_up',
    'archer_push_up',
  ];

  /// Nama fase periodisasi per minggu agar selaras dengan struktur minggu katalog Supabase.
  static String weekPhaseTitle(int weekNumber, int totalWeeks) {
    return _resolveWeekPhase(weekNumber, totalWeeks).label;
  }

  static _WeekPhase _resolveWeekPhase(int weekNumber, int totalWeeks) {
    final safeTotal = totalWeeks < 1 ? 1 : totalWeeks;
    final week = weekNumber.clamp(1, safeTotal);

    if (week == safeTotal) {
      return const _WeekPhase(
        label: 'Deload & Retest',
        setsDelta: -1,
        repsDelta: 0,
        targetRir: 3,
        restSeconds: 75,
        progressionStep: 0,
      );
    }

    if (safeTotal >= 6 && week % 4 == 0) {
      return const _WeekPhase(
        label: 'Deload',
        setsDelta: -1,
        repsDelta: 0,
        targetRir: 3,
        restSeconds: 75,
        progressionStep: 0,
      );
    }

    final foundationEnd = (safeTotal / 3).ceil();
    if (week <= foundationEnd) {
      return const _WeekPhase(
        label: 'Foundation',
        setsDelta: 0,
        repsDelta: 0,
        targetRir: 3,
        restSeconds: 60,
        progressionStep: 0,
      );
    }

    final buildEnd = ((safeTotal * 2) / 3).ceil();
    if (week <= buildEnd) {
      return const _WeekPhase(
        label: 'Progressive Build',
        setsDelta: 1,
        repsDelta: 2,
        targetRir: 2,
        restSeconds: 60,
        progressionStep: 1,
      );
    }

    return const _WeekPhase(
      label: 'Peak Intensity',
      setsDelta: 1,
      repsDelta: 3,
      targetRir: 1,
      restSeconds: 50,
      progressionStep: 2,
    );
  }

  /// Men-generate program latihan dinamis lengkap multi-minggu (mengikuti struktur minggu katalog).
  GeneratedProgramResult generate({
    required UserProfileEntity userProfile,
    required List<Exercise> catalogExercises,
    String? startingPushExerciseId,
    DateTime? startDate,
  }) {
    if (catalogExercises.isEmpty) {
      throw StateError(
        'Cannot generate a workout plan because the exercise catalog is empty.',
      );
    }

    final now = startDate ?? DateTime.now();
    final programId = 'prog_${userProfile.id}_${now.millisecondsSinceEpoch}';
    final totalWeeks = userProfile.targetTimeframeWeeks > 0
        ? userProfile.targetTimeframeWeeks
        : 8;

    // 1. Tentukan latihan dorong awal (Primary Horizontal Push) sesuai hasil Onboarding
    final primaryPushId =
        startingPushExerciseId ?? _resolveStartingPush(userProfile);

    // 2. Tentukan nama program berdasarkan Goal pengguna
    String programName;
    if (userProfile.goal.contains('fat_loss') ||
        userProfile.goal.contains('cut')) {
      programName = 'Fat Loss & Conditioning';
    } else if (userProfile.goal.contains('maintain')) {
      programName = 'Maintain & Stay Fit';
    } else {
      programName = 'Bulking Program';
    }

    final program = TrainingProgramEntity(
      id: programId,
      userId: userProfile.id,
      name: programName,
      status: 'active',
      startDate: now,
      endDate: now.add(Duration(days: totalWeeks * 7)),
      weeklyFrequency: userProfile.weeklyFrequency,
      targetDurationMinutes: userProfile.preferredDurationMin,
      createdAt: now,
      updatedAt: now,
    );

    // 3. Bangun sesi terperiodisasi untuk setiap minggu (Week 1..totalWeeks)
    final List<ProgramSessionDetail> sessions = [];
    final freq = userProfile.weeklyFrequency;
    final availableIds = catalogExercises.map((e) => e.id).toSet();

    for (var week = 1; week <= totalWeeks; week++) {
      final phase = _resolveWeekPhase(week, totalWeeks);
      final weekPushId = _resolvePushVariationForPhase(
        basePushId: primaryPushId,
        progressionStep: phase.progressionStep,
        availableExerciseIds: availableIds,
        user: userProfile,
      );
      final templates = _buildWeeklyTemplates(
        frequency: freq,
        primaryPushId: weekPushId,
        userProfile: userProfile,
      );

      for (final tpl in templates) {
        final dayNumber = ((week - 1) * 7) + tpl.dayInWeek;
        sessions.add(
          _buildSession(
            programId: programId,
            dayNumber: dayNumber,
            sessionName: tpl.sessionName,
            focusLabel: '${tpl.focusLabel} • ${phase.label}',
            targetDurationMin: userProfile.preferredDurationMin,
            exerciseBlueprints: tpl.blueprints,
            catalogExercises: catalogExercises,
            phase: phase,
            now: now,
          ),
        );
      }
    }

    return GeneratedProgramResult(program: program, sessions: sessions);
  }

  String _resolvePushVariationForPhase({
    required String basePushId,
    required int progressionStep,
    required Set<String> availableExerciseIds,
    required UserProfileEntity user,
  }) {
    if (progressionStep <= 0) return basePushId;
    if (user.trainingLimitations.contains('wrist_pain') ||
        user.trainingLimitations.contains('wrist')) {
      return basePushId;
    }

    final baseIndex = _pushProgressionLadder.indexOf(basePushId);
    if (baseIndex == -1) return basePushId;

    for (
      var step = (baseIndex + progressionStep).clamp(
        baseIndex,
        _pushProgressionLadder.length - 1,
      );
      step > baseIndex;
      step--
    ) {
      final candidate = _pushProgressionLadder[step];
      if (availableExerciseIds.contains(candidate)) {
        return candidate;
      }
    }
    return basePushId;
  }

  List<_SessionTemplate> _buildWeeklyTemplates({
    required int frequency,
    required String primaryPushId,
    required UserProfileEntity userProfile,
  }) {
    if (frequency <= 2) {
      return [
        _SessionTemplate(
          dayInWeek: 1,
          sessionName: 'Full Body A',
          focusLabel: 'Push, Squat & Core',
          blueprints: _get2DaySession1Blueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 2,
          sessionName: 'Full Body B',
          focusLabel: 'Pull, Hinge & Lunge',
          blueprints: _get2DaySession2Blueprint(userProfile),
        ),
      ];
    }
    if (frequency == 3) {
      return [
        _SessionTemplate(
          dayInWeek: 1,
          sessionName: 'Full Body A',
          focusLabel: 'Chest, Quads & Core Stability',
          blueprints: _get3DaySessionABlueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 2,
          sessionName: 'Full Body B',
          focusLabel: 'Back, Hamstrings & Dynamics',
          blueprints: _get3DaySessionBBlueprint(userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 3,
          sessionName: 'Full Body C',
          focusLabel: 'Legs Balance & Arms Foundation',
          blueprints: _get3DaySessionCBlueprint(primaryPushId, userProfile),
        ),
      ];
    }
    if (frequency == 4) {
      return [
        _SessionTemplate(
          dayInWeek: 1,
          sessionName: 'Upper Body (Push)',
          focusLabel: 'Chest, Shoulders & Triceps',
          blueprints: _get3DaySessionABlueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 2,
          sessionName: 'Lower Body',
          focusLabel: 'Quads, Glutes & Calves',
          blueprints: _get3DaySessionBBlueprint(userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 3,
          sessionName: 'Upper Body (Pull)',
          focusLabel: 'Back, Biceps & Posture',
          blueprints: _get3DaySessionCBlueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 4,
          sessionName: 'Full Body Conditioning',
          focusLabel: 'Full Body & Core Dynamics',
          blueprints: _get2DaySession1Blueprint(primaryPushId, userProfile),
        ),
      ];
    }
    if (frequency == 5) {
      return [
        _SessionTemplate(
          dayInWeek: 1,
          sessionName: 'Upper Body (Push)',
          focusLabel: 'Chest, Shoulders & Triceps',
          blueprints: _get3DaySessionABlueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 2,
          sessionName: 'Lower Body A',
          focusLabel: 'Quads, Calves & Core',
          blueprints: _get3DaySessionBBlueprint(userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 3,
          sessionName: 'Upper Body (Pull)',
          focusLabel: 'Back, Biceps & Posture',
          blueprints: _get3DaySessionCBlueprint(primaryPushId, userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 4,
          sessionName: 'Lower Body B',
          focusLabel: 'Glutes, Hamstrings & Stability',
          blueprints: _get2DaySession2Blueprint(userProfile),
        ),
        _SessionTemplate(
          dayInWeek: 5,
          sessionName: 'Full Body & Core',
          focusLabel: 'Core, Endurance & Agility',
          blueprints: _get2DaySession1Blueprint(primaryPushId, userProfile),
        ),
      ];
    }
    return [
      _SessionTemplate(
        dayInWeek: 1,
        sessionName: 'Push A',
        focusLabel: 'Chest & Triceps Focus',
        blueprints: _get3DaySessionABlueprint(primaryPushId, userProfile),
      ),
      _SessionTemplate(
        dayInWeek: 2,
        sessionName: 'Pull A',
        focusLabel: 'Upper Back & Biceps',
        blueprints: _get3DaySessionCBlueprint(primaryPushId, userProfile),
      ),
      _SessionTemplate(
        dayInWeek: 3,
        sessionName: 'Legs A',
        focusLabel: 'Quads & Calves Heavy',
        blueprints: _get3DaySessionBBlueprint(userProfile),
      ),
      _SessionTemplate(
        dayInWeek: 4,
        sessionName: 'Push B',
        focusLabel: 'Shoulders & Chest Volume',
        blueprints: _get3DaySessionABlueprint(primaryPushId, userProfile),
      ),
      _SessionTemplate(
        dayInWeek: 5,
        sessionName: 'Pull B',
        focusLabel: 'Lats & Core Dynamics',
        blueprints: _get3DaySessionCBlueprint(primaryPushId, userProfile),
      ),
      _SessionTemplate(
        dayInWeek: 6,
        sessionName: 'Legs B',
        focusLabel: 'Hamstrings, Glutes & Mobility',
        blueprints: _get2DaySession2Blueprint(userProfile),
      ),
    ];
  }

  // ===========================================================================
  // PRIVATE HELPER BLUEPRINTS
  // ===========================================================================

  String _resolveStartingPush(UserProfileEntity user) {
    if (user.trainingLimitations.contains('wrist_pain') ||
        user.trainingLimitations.contains('wrist')) {
      return 'incline_push_up';
    }

    switch (user.experienceLevel) {
      case 'beginner':
        return 'knee_push_up';
      case 'advanced':
        return 'diamond_push_up';
      case 'intermediate':
      default:
        return 'push_up';
    }
  }

  List<_ExerciseBlueprint> _get3DaySessionABlueprint(
    String pushId,
    UserProfileEntity user,
  ) {
    final list = [
      _ExerciseBlueprint(
        exerciseId: pushId,
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 12,
      ),
      _ExerciseBlueprint(
        exerciseId: 'squat',
        stage: 'main',
        targetSets: 3,
        minReps: 10,
        maxReps: 15,
      ),
      _ExerciseBlueprint(
        exerciseId: 'plank',
        stage: 'main',
        targetSets: 3,
        minReps: 30,
        maxReps: 45,
        targetDurationSeconds: 45,
      ),
    ];

    // Jika durasi >= 30 menit, tambahkan latihan pendukung
    if (user.preferredDurationMin >= 30) {
      list.add(
        _ExerciseBlueprint(
          exerciseId: 'glute_bridge',
          stage: 'main',
          targetSets: 3,
          minReps: 12,
          maxReps: 15,
        ),
      );
    }
    return list;
  }

  List<_ExerciseBlueprint> _get3DaySessionBBlueprint(UserProfileEntity user) {
    final list = [
      _ExerciseBlueprint(
        exerciseId: 'doorframe_row',
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 12,
      ),
      _ExerciseBlueprint(
        exerciseId: 'glute_bridge',
        stage: 'main',
        targetSets: 3,
        minReps: 10,
        maxReps: 15,
      ),
      _ExerciseBlueprint(
        exerciseId: 'mountain_climber',
        stage: 'main',
        targetSets: 3,
        minReps: 15,
        maxReps: 20,
      ),
    ];

    if (user.preferredDurationMin >= 30) {
      list.add(
        _ExerciseBlueprint(
          exerciseId: 'calf_raise',
          stage: 'main',
          targetSets: 3,
          minReps: 15,
          maxReps: 20,
        ),
      );
    }
    return list;
  }

  List<_ExerciseBlueprint> _get3DaySessionCBlueprint(
    String pushId,
    UserProfileEntity user,
  ) {
    // Untuk hari C, berikan variasi kaki unilateral (Split Squat) + push sekunder
    final list = [
      _ExerciseBlueprint(
        exerciseId: 'split_squat',
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 10,
      ),
      _ExerciseBlueprint(
        exerciseId: pushId == 'push_up' ? 'incline_push_up' : pushId,
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 12,
      ),
      _ExerciseBlueprint(
        exerciseId: 'calf_raise',
        stage: 'main',
        targetSets: 3,
        minReps: 15,
        maxReps: 20,
      ),
    ];

    if (user.preferredDurationMin >= 30) {
      list.add(
        _ExerciseBlueprint(
          exerciseId: 'plank',
          stage: 'main',
          targetSets: 3,
          minReps: 30,
          maxReps: 45,
          targetDurationSeconds: 45,
        ),
      );
    }
    return list;
  }

  List<_ExerciseBlueprint> _get2DaySession1Blueprint(
    String pushId,
    UserProfileEntity user,
  ) {
    final list = [
      _ExerciseBlueprint(
        exerciseId: pushId,
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 12,
      ),
      _ExerciseBlueprint(
        exerciseId: 'squat',
        stage: 'main',
        targetSets: 3,
        minReps: 10,
        maxReps: 15,
      ),
      _ExerciseBlueprint(
        exerciseId: 'plank',
        stage: 'main',
        targetSets: 3,
        minReps: 30,
        maxReps: 45,
        targetDurationSeconds: 45,
      ),
    ];
    if (user.preferredDurationMin >= 30) {
      list.add(
        _ExerciseBlueprint(
          exerciseId: 'calf_raise',
          stage: 'main',
          targetSets: 3,
          minReps: 15,
          maxReps: 20,
        ),
      );
    }
    return list;
  }

  List<_ExerciseBlueprint> _get2DaySession2Blueprint(UserProfileEntity user) {
    final list = [
      _ExerciseBlueprint(
        exerciseId: 'doorframe_row',
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 12,
      ),
      _ExerciseBlueprint(
        exerciseId: 'glute_bridge',
        stage: 'main',
        targetSets: 3,
        minReps: 10,
        maxReps: 15,
      ),
      _ExerciseBlueprint(
        exerciseId: 'split_squat',
        stage: 'main',
        targetSets: 3,
        minReps: 8,
        maxReps: 10,
      ),
    ];
    if (user.preferredDurationMin >= 30) {
      list.add(
        _ExerciseBlueprint(
          exerciseId: 'mountain_climber',
          stage: 'main',
          targetSets: 3,
          minReps: 15,
          maxReps: 20,
        ),
      );
    }
    return list;
  }

  ProgramSessionDetail _buildSession({
    required String programId,
    required int dayNumber,
    required String sessionName,
    required String focusLabel,
    required int targetDurationMin,
    required List<_ExerciseBlueprint> exerciseBlueprints,
    required List<Exercise> catalogExercises,
    required _WeekPhase phase,
    required DateTime now,
  }) {
    final sessionId = 'sess_${programId}_day$dayNumber';

    final sessionEntity = ProgramSessionEntity(
      id: sessionId,
      programId: programId,
      dayNumber: dayNumber,
      name: sessionName,
      focusLabel: focusLabel,
      targetDurationMinutes: targetDurationMin,
      createdAt: now,
    );

    final List<ProgramExerciseDetailItem> exerciseItems = [];
    int sort = 1;

    for (final bp in exerciseBlueprints) {
      // Cari model exercise dari catalog
      final ex = catalogExercises.firstWhere(
        (e) => e.id == bp.exerciseId,
        orElse: () => throw StateError(
          'Required exercise "${bp.exerciseId}" is missing from the exercise catalog.',
        ),
      );

      final isMain = bp.stage == 'main';
      final adjustedSets = isMain
          ? (bp.targetSets + phase.setsDelta).clamp(2, 6)
          : bp.targetSets;
      final repOffset = bp.targetDurationSeconds != null
          ? phase.repsDelta * 5
          : phase.repsDelta;
      final adjustedMinReps = (bp.minReps + repOffset).clamp(1, 120);
      final adjustedMaxReps = (bp.maxReps + repOffset).clamp(
        adjustedMinReps,
        150,
      );

      final prescription = ProgramExerciseEntity(
        id: 'pe_${sessionId}_$sort',
        programSessionId: sessionId,
        exerciseId: ex.id,
        sortOrder: sort,
        stage: bp.stage,
        targetSets: adjustedSets,
        minReps: adjustedMinReps,
        maxReps: adjustedMaxReps,
        targetRir: phase.targetRir,
        restSeconds: _resolveRestSeconds(phase, bp, ex),
      );

      exerciseItems.add(
        ProgramExerciseDetailItem(prescription: prescription, exercise: ex),
      );
      sort++;
    }

    return ProgramSessionDetail(
      session: sessionEntity,
      exercises: exerciseItems,
    );
  }

  int _resolveRestSeconds(
    _WeekPhase phase,
    _ExerciseBlueprint bp,
    Exercise ex,
  ) {
    if (bp.stage == 'warmup' || bp.stage == 'cooldown') {
      return 30;
    }
    if (ex.trackingType == TrackingType.duration ||
        bp.targetDurationSeconds != null) {
      return (phase.restSeconds - 15).clamp(30, 90);
    }
    return phase.restSeconds;
  }
}

class _WeekPhase {
  final String label;
  final int setsDelta;
  final int repsDelta;
  final int targetRir;
  final int restSeconds;
  final int progressionStep;

  const _WeekPhase({
    required this.label,
    required this.setsDelta,
    required this.repsDelta,
    required this.targetRir,
    required this.restSeconds,
    required this.progressionStep,
  });
}

class _SessionTemplate {
  final int dayInWeek;
  final String sessionName;
  final String focusLabel;
  final List<_ExerciseBlueprint> blueprints;

  const _SessionTemplate({
    required this.dayInWeek,
    required this.sessionName,
    required this.focusLabel,
    required this.blueprints,
  });
}

class _ExerciseBlueprint {
  final String exerciseId;
  final String stage;
  final int targetSets;
  final int minReps;
  final int maxReps;
  final int? targetDurationSeconds;

  const _ExerciseBlueprint({
    required this.exerciseId,
    required this.stage,
    required this.targetSets,
    required this.minReps,
    required this.maxReps,
    this.targetDurationSeconds,
  });
}
