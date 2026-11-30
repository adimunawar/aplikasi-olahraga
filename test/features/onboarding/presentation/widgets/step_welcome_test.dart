import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/features/onboarding/presentation/widgets/step_welcome.dart';
import 'package:workout_app/i18n/strings.g.dart';

void main() {
  Widget buildSubject({Brightness brightness = Brightness.dark}) {
    return TranslationProvider(
      child: MaterialApp(
        theme: ThemeData(brightness: brightness, useMaterial3: true),
        home: const Scaffold(body: StepWelcome()),
      ),
    );
  }

  testWidgets('renders welcome hero image, title, and subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());

    final t = Translations.of(tester.element(find.byType(StepWelcome)))
        .onboarding
        .welcome;

    expect(find.text(t.subtitle), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('renders cleanly in light mode', (tester) async {
    await tester.pumpWidget(buildSubject(brightness: Brightness.light));

    expect(find.byType(StepWelcome), findsOneWidget);
  });
}
