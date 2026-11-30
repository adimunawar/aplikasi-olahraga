import 'package:material_ui/material_ui.dart';

import 'package:workout_app/core/theme/app_typography.dart';
import 'package:workout_app/features/workouts/domain/models/week_progress.dart';
import 'package:workout_app/features/workouts/presentation/widgets/my_program/weekly_schedule_selector.dart';
import 'package:workout_app/features/workouts/presentation/widgets/my_program/workout_session_card.dart';
import 'package:workout_app/features/workouts/presentation/widgets/workouts_empty_states.dart';
import 'package:workout_app/i18n/strings.g.dart';

import '../../../domain/models/program_day.dart';
import '../../../domain/models/workout_program.dart';

class ProgramDetailScheduleTab extends StatelessWidget {
  final WorkoutProgram program;
  final int selectedWeek;
  final ValueChanged<int> onSelectWeek;
  final ValueChanged<ProgramDay> onDayTap;

  const ProgramDetailScheduleTab({
    super.key,
    required this.program,
    required this.selectedWeek,
    required this.onSelectWeek,
    required this.onDayTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final week = program.weeks.isEmpty
        ? null
        : program.weeks.firstWhere(
            (w) => w.weekNumber == selectedWeek,
            orElse: () => program.weeks.first,
          );
    final days = week?.days ?? const <ProgramDay>[];
    final workoutCount = days.where((d) => !d.isRest).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t.workouts.weeklySchedule.title,
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 16.5,
                color: colorScheme.onSurface,
              ),
            ),
            Text(
              t.workouts.weeklySchedule.workoutCount(
                completed: 0,
                total: workoutCount,
              ),
              style: AppTypography.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        WeeklyScheduleSelector(
          selectedWeek: selectedWeek,
          currentWeek: 0,
          totalWeeks: program.weeks.length,
          weekProgress: const <int, WeekProgress>{},
          onWeekSelected: onSelectWeek,
        ),
        const SizedBox(height: 16),
        if (days.isEmpty) const NoScheduledWorkoutsState(),
        for (final day in days) ...[
          WorkoutSessionCard(
            dayNumber: day.day,
            dateText: t.workouts.session.day(n: day.day),
            title:
                day.title ??
                (day.isRest ? t.workouts.session.status.rest : day.focus),
            focusLabel: _focusLabel(day),
            durationMinutes: day.estimatedDurationMinutes,
            isCompleted: false,
            isInProgress: false,
            isActiveToday: false,
            isMissed: false,
            isRestDay: day.isRest,
            onTap: day.isRest ? null : () => onDayTap(day),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  String? _focusLabel(ProgramDay day) {
    if (day.isRest || day.focus.isEmpty || day.focus == day.title) return null;
    return day.focus;
  }
}
