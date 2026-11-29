import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/features/onboarding/presentation/widgets/onboarding_bottom_bar.dart';
import 'package:workout_app/i18n/strings.g.dart';

void main() {
  Widget buildSubject({
    required int currentStep,
    int totalSteps = 8,
    bool isLoading = false,
    VoidCallback? onNext,
    VoidCallback? onComplete,
    VoidCallback? onSignIn,
    Brightness brightness = Brightness.dark,
  }) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        home: Scaffold(
          bottomNavigationBar: OnboardingBottomBar(
            currentStep: currentStep,
            totalSteps: totalSteps,
            isLoading: isLoading,
            onNext: onNext ?? () {},
            onComplete: onComplete ?? () {},
            onSignIn: onSignIn,
          ),
        ),
      ),
    );
  }

  testWidgets('step 0 shows getStarted and signIn action and handles taps', (
    tester,
  ) async {
    var nextTapped = false;
    var signInTapped = false;

    await tester.pumpWidget(
      buildSubject(
        currentStep: 0,
        onNext: () => nextTapped = true,
        onSignIn: () => signInTapped = true,
      ),
    );

    final t = Translations.of(tester.element(find.byType(OnboardingBottomBar)))
        .onboarding
        .nav;

    expect(find.text(t.getStarted), findsOneWidget);
    expect(find.text(t.alreadyHaveAccount), findsOneWidget);
    expect(find.text(t.signIn), findsOneWidget);

    await tester.tap(find.text(t.signIn));
    await tester.pump();
    expect(signInTapped, isTrue);

    await tester.tap(find.text(t.getStarted));
    await tester.pump();
    expect(nextTapped, isTrue);
  });

  testWidgets('intermediate and final steps show continue and createMyPlan', (
    tester,
  ) async {
    var nextTapped = false;
    var completeTapped = false;

    await tester.pumpWidget(
      buildSubject(currentStep: 1, onNext: () => nextTapped = true),
    );

    final t = Translations.of(tester.element(find.byType(OnboardingBottomBar)))
        .onboarding
        .nav;

    expect(find.text(t.continueCta), findsOneWidget);
    await tester.tap(find.text(t.continueCta));
    await tester.pump();
    expect(nextTapped, isTrue);

    await tester.pumpWidget(
      buildSubject(
        currentStep: 8,
        brightness: Brightness.light,
        onComplete: () => completeTapped = true,
      ),
    );

    expect(find.text(t.createMyPlan), findsOneWidget);
    await tester.tap(find.text(t.createMyPlan));
    await tester.pump();
    expect(completeTapped, isTrue);
  });
}
