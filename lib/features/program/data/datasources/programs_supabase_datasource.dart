import 'package:flutter/foundation.dart';

import '../../../../core/config/supabase_config.dart';
import '../../domain/models/workout_program.dart';

/// Data source program latihan berbasis Supabase (Headless CMS).
class ProgramsSupabaseDatasource {
  const ProgramsSupabaseDatasource();

  /// Mengambil semua program aktif dari tabel 'programs' di Supabase.
  Future<List<WorkoutProgram>> fetchAllPrograms() async {
    final client = SupabaseConfig.client;
    if (client == null) return const [];

    try {
      final response = await client
          .from('programs')
          .select('''
            *,
            program_weeks (
              *,
              program_days (
                *,
                program_day_exercises (*)
              )
            )
          ''')
          .eq('is_published', true)
          .order('created_at', ascending: false);

      final List<dynamic> dataList = response as List<dynamic>;
      return dataList
          .map(
            (item) => WorkoutProgram.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (e) {
      debugPrint('[Supabase] Error fetching programs: $e');
      return const [];
    }
  }

  /// Mengambil detail satu program spesifik berdasarkan ID.
  Future<WorkoutProgram?> fetchProgramById(String programId) async {
    final client = SupabaseConfig.client;
    if (client == null) return null;

    try {
      final response = await client
          .from('programs')
          .select('''
            *,
            program_weeks (
              *,
              program_days (
                *,
                program_day_exercises (*)
              )
            )
          ''')
          .eq('id', programId)
          .maybeSingle();

      if (response == null) return null;
      return WorkoutProgram.fromJson(Map<String, dynamic>.from(response));
    } catch (e) {
      debugPrint('[Supabase] Error fetching program $programId: $e');
      return null;
    }
  }
}
