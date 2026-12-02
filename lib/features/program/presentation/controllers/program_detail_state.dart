import 'package:flutter/foundation.dart';

import '../../domain/models/workout_program.dart';

/// Immutable UI state for Program Detail screen.
@immutable
class ProgramDetailState {
  final WorkoutProgram? program;
  final int selectedWeek;
  final bool isLoading;
  final bool isStartingProgram;
  final bool isCurrentActive;
  final bool hasPendingWorkoutSession;
  final String? errorMessage;

  const ProgramDetailState({
    this.program,
    this.selectedWeek = 1,
    this.isLoading = false,
    this.isStartingProgram = false,
    this.isCurrentActive = false,
    this.hasPendingWorkoutSession = false,
    this.errorMessage,
  });

  ProgramDetailState copyWith({
    WorkoutProgram? program,
    int? selectedWeek,
    bool resetSelectedWeek = false,
    bool? isLoading,
    bool? isStartingProgram,
    bool? isCurrentActive,
    bool? hasPendingWorkoutSession,
    String? errorMessage,
  }) {
    return ProgramDetailState(
      program: program ?? this.program,
      selectedWeek: resetSelectedWeek ? 1 : (selectedWeek ?? this.selectedWeek),
      isLoading: isLoading ?? this.isLoading,
      isStartingProgram: isStartingProgram ?? this.isStartingProgram,
      isCurrentActive: isCurrentActive ?? this.isCurrentActive,
      hasPendingWorkoutSession:
          hasPendingWorkoutSession ?? this.hasPendingWorkoutSession,
      errorMessage: errorMessage,
    );
  }
}
