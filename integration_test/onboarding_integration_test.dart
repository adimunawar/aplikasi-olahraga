import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/core/theme/app_theme.dart';
import 'package:workout_app/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:workout_app/i18n/strings.g.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('completes 8-step onboarding wizard navigation flow', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.id);

    await tester.pumpWidget(
      ProviderScope(
        child: TranslationProvider(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const OnboardingScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Step 0: Welcome -> Get Started
    expect(find.text(t.onboarding.nav.getStarted), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.getStarted));
    await tester.pumpAndSettle();

    // Step 1: Goal -> Continue
    expect(find.text(t.onboarding.goal.title), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 2: About -> Continue
    expect(find.text(t.onboarding.about.title), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 3: Height -> Continue
    expect(find.text(t.onboarding.about.height), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 4: Weight -> Continue
    expect(
      find.text(t.onboarding.bodyTarget.currentWeight),
      findsAtLeastNWidgets(1),
    );
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 5: Experience -> Continue
    expect(find.text(t.onboarding.experience.title), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 6: Schedule -> Continue
    expect(find.text(t.onboarding.schedule.title), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 7: Equipment -> Continue
    expect(find.text(t.onboarding.equipment.title), findsOneWidget);
    await tester.tap(find.text(t.onboarding.nav.continueCta));
    await tester.pumpAndSettle();

    // Step 8: Limitations -> Final CTA visible
    expect(find.text(t.onboarding.limitations.title), findsOneWidget);
    expect(find.text(t.onboarding.nav.createMyPlan), findsOneWidget);
  });
}
