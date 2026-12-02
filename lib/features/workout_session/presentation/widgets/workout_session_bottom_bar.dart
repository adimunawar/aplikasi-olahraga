import 'package:material_ui/material_ui.dart';

import 'package:workout_app/core/theme/app_typography.dart';
import 'package:workout_app/core/widgets/app_button.dart';
import 'package:workout_app/i18n/strings.g.dart';

/// Bottom action bar for the active workout session screen.
/// Displays either the primary "Complete Set" button or a retry banner
/// when finalizing the workout session fails.
class WorkoutSessionBottomBar extends StatelessWidget {
  final bool hasCompletionError;
  final bool isFinishingSession;
  final bool canCompleteSet;
  final VoidCallback onCompleteSet;
  final VoidCallback onRetryFinish;

  const WorkoutSessionBottomBar({
    super.key,
    required this.hasCompletionError,
    required this.isFinishingSession,
    required this.canCompleteSet,
    required this.onCompleteSet,
    required this.onRetryFinish,
  });

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    if (hasCompletionError) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colorScheme.error.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, color: colorScheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.workoutSession.finishSessionFailed,
                        style: AppTypography.bodySmall.copyWith(
                          color: colorScheme.onErrorContainer,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppButton.primary(
                text: t.workoutSession.retry,
                isLoading: isFinishingSession,
                onPressed: isFinishingSession ? null : onRetryFinish,
              ),
            ],
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: AppButton.primary(
          text: t.workoutSession.completeSet,
          icon: Icons.check_rounded,
          isLoading: isFinishingSession,
          onPressed: canCompleteSet ? onCompleteSet : null,
        ),
      ),
    );
  }
}
