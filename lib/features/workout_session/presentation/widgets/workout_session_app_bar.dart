import 'package:material_ui/material_ui.dart';

import 'package:workout_app/core/theme/app_typography.dart';
import 'package:workout_app/i18n/strings.g.dart';

/// AppBar for the active workout session screen showing exercise progress,
/// back navigation, and the session options menu button.
class WorkoutSessionAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final int currentExerciseIndex;
  final int totalExercises;
  final bool isFinishingSession;
  final bool canShowOptions;
  final VoidCallback onBackPressed;
  final VoidCallback onOptionsPressed;

  const WorkoutSessionAppBar({
    super.key,
    required this.currentExerciseIndex,
    required this.totalExercises,
    required this.isFinishingSession,
    required this.canShowOptions,
    required this.onBackPressed,
    required this.onOptionsPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return AppBar(
      backgroundColor: colorScheme.surface,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back_rounded,
          color: colorScheme.onSurface,
          size: 24,
        ),
        onPressed: isFinishingSession ? null : onBackPressed,
      ),
      title: Text(
        t.workoutSession.exerciseProgress(
          current: currentExerciseIndex + 1,
          total: totalExercises,
        ),
        style: AppTypography.labelLarge.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.more_horiz_rounded,
            color: colorScheme.onSurface,
            size: 26,
          ),
          onPressed: canShowOptions ? onOptionsPressed : null,
        ),
      ],
    );
  }
}
