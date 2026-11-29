import 'package:material_ui/material_ui.dart';

import '../../../../i18n/strings.g.dart';
import 'onboarding_step_header.dart';
import 'step_height/step_height_widgets.dart';

/// Step 3 of 8: Your height (Interactive ruler + character height stage).
class StepHeight extends StatelessWidget {
  final double heightCm;
  final String gender;
  final ValueChanged<double> onHeightChanged;

  const StepHeight({
    super.key,
    required this.heightCm,
    this.gender = 'male',
    required this.onHeightChanged,
  });

  static const double _minHeightCm = 100.0;
  static const double _maxHeightCm = 230.0;

  @override
  Widget build(BuildContext context) {
    final t = Translations.of(context).onboarding.bodyTarget;
    final tAbout = Translations.of(context).onboarding.about;
    final heightRatio =
        ((heightCm - _minHeightCm) / (_maxHeightCm - _minHeightCm)).clamp(
          0.0,
          1.0,
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          OnboardingStepHeader(title: tAbout.height, subtitle: t.subtitle),
          const SizedBox(height: 12),
          Expanded(
            child: CharacterHeightStage(
              heightCm: heightCm,
              unit: tAbout.heightUnit,
              heightRatio: heightRatio,
              gender: gender,
            ),
          ),
          const SizedBox(height: 16),
          HeightRulerCard(
            label: tAbout.height,
            unit: tAbout.heightUnit,
            heightCm: heightCm,
            minHeightCm: _minHeightCm,
            maxHeightCm: _maxHeightCm,
            onChanged: onHeightChanged,
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
