import 'package:workout_app/core/config/supabase_config.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/day_activity.dart';
import '../../domain/models/progress_metrics.dart';
import '../../domain/models/weight_record.dart';
import '../../domain/models/workout_history_item.dart';
import '../../domain/models/movement_volume_data.dart';
import '../../domain/models/progression_milestone.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_supabase_datasource.dart';

/// Implementasi ProgressRepository (Offline-First):
/// Data personal dibaca dari SQLite. Kegagalan pembacaan lokal diteruskan agar
/// controller dapat menampilkan error, bukan menyamarkannya sebagai data kosong.
class ProgressRepositoryImpl implements ProgressRepository {
  final ProgressSupabaseDatasource remoteDatasource;
  final AppDatabase localDatabase;

  const ProgressRepositoryImpl({
    this.remoteDatasource = const ProgressSupabaseDatasource(),
    required this.localDatabase,
  });

  @override
  Future<ProgressMetrics> getMetrics() async {
    final completed = await localDatabase.getCompletedSessionsCount();
    final calories = await localDatabase.getTotalCaloriesBurned();
    final streak = await localDatabase.getCurrentStreak();
    final thisWeek = await localDatabase.getThisWeekCompletedCount();
    final profile = await localDatabase.getUserProfile();
    final sessions = await localDatabase.getRecentWorkoutSessions(
      limit: 10000,
    );
    final totalMinutes =
        sessions
            .where((session) => session.status.name == 'completed')
            .fold<int>(0, (sum, session) => sum + session.durationSeconds) ~/
        60;

    return ProgressMetrics(
      workoutCount: completed,
      caloriesBurned: calories,
      totalMinutes: totalMinutes,
      streakDays: streak,
      completedThisWeek: thisWeek,
      weeklyTarget: profile.weeklyFrequency,
    );
  }

  @override
  Future<List<WeightRecord>> getWeightHistory() async {
    // Cloud Sync bersifat opsional: jika remote gagal, lanjutkan dengan cache.
    if (SupabaseConfig.canSyncToCloud) {
      try {
        final remoteRecords = await remoteDatasource.fetchWeightHistory();
        if (remoteRecords.isNotEmpty) {
          return remoteRecords;
        }
      } catch (_) {
        // Kegagalan remote tidak boleh menghalangi data lokal.
      }
    }

    final measurements = await localDatabase.getWeightHistory();
    return measurements
        .map(
          (m) => WeightRecord(
            id: m.id,
            weightKg: m.value,
            recordedAt: m.recordedAt,
          ),
        )
        .toList();
  }

  @override
  Future<List<WorkoutHistoryItem>> getRecentWorkouts({int limit = 5}) async {
    final localSessions = await localDatabase.getRecentWorkoutSessions(
      limit: limit,
    );
    if (localSessions.isNotEmpty) {
      return localSessions.map((s) {
        final durMin = (s.durationSeconds / 60).round();
        final dateStr =
            '${s.startedAt.day}/${s.startedAt.month}/${s.startedAt.year}';
        return WorkoutHistoryItem(
          id: s.id,
          title: s.programTitle.isNotEmpty ? s.programTitle : 'Workout',
          dateText: dateStr,
          durationText: '$durMin min',
          caloriesText: '${s.caloriesBurned} kcal',
        );
      }).toList();
    }

    // Remote hanya fallback saat cache lokal valid tetapi belum berisi data.
    if (SupabaseConfig.canSyncToCloud) {
      try {
        return await remoteDatasource.fetchRecentWorkouts(limit: limit);
      } catch (_) {
        // Riwayat lokal yang kosong tetap valid ketika remote tidak tersedia.
      }
    }

    return const [];
  }

  @override
  Future<List<DayActivity>> getWeeklyActivity() async {
    final localActivity = await localDatabase.getWeeklyActivityMinutes();
    const daysOrder = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return daysOrder
        .map((day) => DayActivity(day: day, minutes: localActivity[day] ?? 0))
        .toList();
  }

  @override
  Future<List<MovementVolumeData>> getMovementVolume() async {
    final rows = await localDatabase.getWeeklyMovementVolume();
    return rows.map((r) => MovementVolumeData.fromMap(r)).toList();
  }

  @override
  Future<List<ProgressionMilestone>> getProgressionMilestones({
    int limit = 5,
  }) async {
    final decisions = await localDatabase.getRecentProgressionMilestones(
      limit: limit,
    );
    return decisions.map((d) {
      String? nextExId;
      final nextMap = d.nextPrescriptionMap;
      if (nextMap != null && nextMap.containsKey('suggested_exercise_id')) {
        nextExId = nextMap['suggested_exercise_id'] as String?;
      }
      return ProgressionMilestone(
        exerciseId: d.exerciseId,
        decision: d.decision,
        reason: d.reason,
        date: d.createdAt,
        nextExerciseId: nextExId,
      );
    }).toList();
  }

  @override
  Future<void> recordWeight(double weightKg) async {
    // Simpan lokal terlebih dahulu; remote sync tidak boleh membatalkan
    // keberhasilan pencatatan lokal.
    await localDatabase.recordBodyWeight(weightKg);

    try {
      await remoteDatasource.recordWeight(weightKg: weightKg);
    } catch (_) {
      // Local-first: data lokal tetap tersimpan jika cloud tidak tersedia.
    }
  }
}
