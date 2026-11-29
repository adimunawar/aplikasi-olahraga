import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/features/onboarding/presentation/widgets/step_weight.dart';
import 'package:workout_app/i18n/strings.g.dart';

void main() {
  Widget buildSubject({
    double currentWeightKg = 65,
    double targetWeightKg = 62,
    String goal = 'fat_loss',
    ValueChanged<double>? onCurrentWeightChanged,
    ValueChanged<double>? onTargetWeightChanged,
    Brightness brightness = Brightness.dark,
  }) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        home: Scaffold(
          body: StepWeight(
            currentWeightKg: currentWeightKg,
            targetWeightKg: targetWeightKg,
            goal: goal,
            onCurrentWeightChanged: onCurrentWeightChanged ?? (_) {},
            onTargetWeightChanged: onTargetWeightChanged ?? (_) {},
          ),
        ),
      ),
    );
  }

  testWidgets('renders weight steppers and handles increment taps', (
    tester,
  ) async {
    double? updatedCurrentWeight;
    double? updatedTargetWeight;

    await tester.pumpWidget(
      buildSubject(
        onCurrentWeightChanged: (val) => updatedCurrentWeight = val,
        onTargetWeightChanged: (val) => updatedTargetWeight = val,
      ),
    );

    final addButtons = find.byIcon(Icons.add_rounded);
    expect(addButtons, findsNWidgets(2));

    await tester.tap(addButtons.first);
    await tester.pump();
    expect(updatedCurrentWeight, 65.5);

    await tester.tap(addButtons.last);
    await tester.pump();
    expect(updatedTargetWeight, 62.5);
  });

  testWidgets('shows warning icon when goal mismatches target weight', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(currentWeightKg: 65, targetWeightKg: 72, goal: 'fat_loss'),
    );

    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('renders cleanly in light mode', (tester) async {
    await tester.pumpWidget(buildSubject(brightness: Brightness.light));

    expect(find.byType(StepWeight), findsOneWidget);
  });
}
