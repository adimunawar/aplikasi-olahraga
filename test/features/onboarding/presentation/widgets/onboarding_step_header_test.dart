import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/features/onboarding/presentation/widgets/onboarding_step_header.dart';

void main() {
  testWidgets('renders title and subtitle in dark and light mode', (
    tester,
  ) async {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness, useMaterial3: true),
          home: const Scaffold(
            body: OnboardingStepHeader(
              title: 'Sample Title',
              subtitle: 'Sample Subtitle',
            ),
          ),
        ),
      );

      expect(find.text('Sample Title'), findsOneWidget);
      expect(find.text('Sample Subtitle'), findsOneWidget);
    }
  });
}
