import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/features/onboarding/presentation/widgets/onboarding_top_header.dart';
import 'package:workout_app/i18n/strings.g.dart';

void main() {
  Widget buildSubject({
    required int currentStep,
    int totalSteps = 8,
    VoidCallback? onBack,
    Brightness brightness = Brightness.dark,
  }) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        home: Scaffold(
          body: OnboardingTopHeader(
            currentStep: currentStep,
            totalSteps: totalSteps,
            onBack: onBack ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets('hides back button and progress on step 0', (tester) async {
    await tester.pumpWidget(buildSubject(currentStep: 0));

    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('shows step progress, back button, and handles tap', (
    tester,
  ) async {
    var backTapped = false;

    await tester.pumpWidget(
      buildSubject(currentStep: 3, onBack: () => backTapped = true),
    );

    final t = Translations.of(tester.element(find.byType(OnboardingTopHeader)))
        .onboarding
        .nav;

    expect(find.text(t.progress(current: 3, total: 8)), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    expect(backTapped, isTrue);
  });
}
