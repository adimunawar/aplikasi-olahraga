import 'package:material_ui/material_ui.dart';

import '../../../../i18n/strings.g.dart';
import 'onboarding_step_header.dart';
import 'step_limitations/step_limitations_widgets.dart';

/// Step 8 of 8: Any limitations or considerations? (Light & Dark Mode)
class StepLimitations extends StatelessWidget {
  final List<String> selectedLimitations;
  final ValueChanged<String> onToggleLimitation;

  const StepLimitations({
    super.key,
    required this.selectedLimitations,
    required this.onToggleLimitation,
  });

  static const Map<String, String> _assetImages = {
    'none': 'assets/images/normal.webp',
    'knee': 'assets/images/lutut.webp',
    'back': 'assets/images/punggung.webp',
    'shoulder': 'assets/images/bahu.webp',
    'wrist': 'assets/images/hand.webp',
    'other': 'assets/images/more.webp',
  };

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context).onboarding.limitations;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accentColor = isDark ? colorScheme.primary : AppColors.greenBrand;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingStepHeader(title: t.title, subtitle: t.subtitle),
          const SizedBox(height: 20),
          for (final opt in t.options) ...[
            LimitationCard(
              label: opt.label,
              imagePath: _assetImages[opt.id],
              isSelected: selectedLimitations.contains(opt.id),
              onTap: () => onToggleLimitation(opt.id),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
