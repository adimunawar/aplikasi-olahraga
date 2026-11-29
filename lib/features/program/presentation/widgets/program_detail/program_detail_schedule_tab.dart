import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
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
    final colorScheme = Theme.of(context).colorScheme;
    final week = program.weeks.isEmpty
        ? null
        : program.weeks.firstWhere(
            (w) => w.weekNumber == selectedWeek,
            orElse: () => program.weeks.first,
          );
    final days = week?.days ?? const <ProgramDay>[];
    final workoutCount = days.where((d) => !d.isRest).length;
    final firstWorkoutDay = days.where((d) => !d.isRest).firstOrNull?.day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (program.weeks.length > 1) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: program.weeks.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final wk = program.weeks[index].weekNumber;
                final isSelected = wk == selectedWeek;
                return ChoiceChip(
                  label: Text('W$wk'),
                  selected: isSelected,
                  onSelected: (_) => onSelectWeek(wk),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Week $selectedWeek • ${week?.title ?? 'Foundation'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Text(
              '$workoutCount Sessions',
              style: AppTypography.bodySmall.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final day in days) ...[
          _SessionDayCard(
            day: day,
            isPrimaryNext: !day.isRest && day.day == firstWorkoutDay,
            onTap: () => onDayTap(day),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SessionDayCard extends StatelessWidget {
  final ProgramDay day;
  final bool isPrimaryNext;
  final VoidCallback onTap;

  const _SessionDayCard({
    required this.day,
    required this.isPrimaryNext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: isDark
                ? colorScheme.surfaceContainerHigh
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPrimaryNext
                  ? colorScheme.primary.withValues(alpha: 0.7)
                  : colorScheme.outlineVariant,
              width: isPrimaryNext ? 1.5 : 1.1,
            ),
            boxShadow: isDark ? null : AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isPrimaryNext
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  day.isRest
                      ? Icons.self_improvement_rounded
                      : (isPrimaryNext
                            ? Icons.play_arrow_rounded
                            : Icons.schedule_rounded),
                  color: isPrimaryNext
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Day ${day.day} • ${day.title ?? day.focus}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      day.isRest
                          ? 'Active recovery & rest'
                          : '${day.estimatedDurationMinutes} min • ${day.items.length} exercises',
                      style: AppTypography.bodySmall.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isPrimaryNext)
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                )
              else
                Text(
                  day.isRest ? 'Rest' : 'Up next',
                  style: AppTypography.labelSmall.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
