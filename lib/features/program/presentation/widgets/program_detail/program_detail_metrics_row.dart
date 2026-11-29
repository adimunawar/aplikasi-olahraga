import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/models/workout_program.dart';

class ProgramDetailMetricsRow extends StatelessWidget {
  final WorkoutProgram program;

  const ProgramDetailMetricsRow({super.key, required this.program});

  int _estimateDailyMinutes() {
    if (program.weeks.isEmpty) return 30;
    final workoutDays = program.weeks.first.days
        .where((d) => !d.isRest)
        .toList();
    if (workoutDays.isEmpty) return 30;
    final total = workoutDays.fold<int>(
      0,
      (sum, d) => sum + d.estimatedDurationMinutes,
    );
    return (total / workoutDays.length).round();
  }

  @override
  Widget build(BuildContext context) {
    final dailyMin = _estimateDailyMinutes();

    return Row(
      children: [
        Expanded(
          child: _MetricPillCard(
            value: '${program.totalWeeks} Weeks',
            label: 'Duration',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricPillCard(value: '$dailyMin Min', label: 'Daily'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricPillCard(
            value: program.difficulty.label,
            label: 'Difficulty',
          ),
        ),
      ],
    );
  }
}

class _MetricPillCard extends StatelessWidget {
  final String value;
  final String label;

  const _MetricPillCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? colorScheme.surfaceContainerHigh : colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant, width: 1.1),
        boxShadow: isDark ? null : AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              fontSize: 11,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
