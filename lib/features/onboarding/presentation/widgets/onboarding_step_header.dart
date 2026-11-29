import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_typography.dart';

/// Shared title + subtitle header for onboarding step screens.
class OnboardingStepHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const OnboardingStepHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.displayMedium.copyWith(
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            fontSize: 26,
            height: 1.15,
            letterSpacing: -0.5,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: AppTypography.bodySmall.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
