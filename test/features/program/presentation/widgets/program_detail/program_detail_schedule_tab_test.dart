import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/core/theme/app_theme.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/models/program_day.dart';
import 'package:workout_app/features/program/domain/models/workout_program.dart';
import 'package:workout_app/features/program/presentation/widgets/program_detail/program_detail_schedule_tab.dart';
import 'package:workout_app/i18n/strings.g.dart';

WorkoutProgram _sampleProgram() {
  return const WorkoutProgram(
    id: 'upper_body_strength',
    title: LocalizedString(
      id: 'Upper Body Strength',
      en: 'Upper Body Strength',
    ),
    description: LocalizedString(
      id: 'Latihan kekuatan tubuh bagian atas.',
      en: 'Build stronger chest, back and arms.',
    ),
    category: ProgramCategory.bulking,
    difficulty: ProgramDifficulty.beginner,
    totalWeeks: 2,
    daysPerWeek: 2,
    bannerAsset: 'assets/images/coach_hero.png',
    weeks: [
      ProgramWeek(
        weekNumber: 1,
        title: 'Foundation',
        days: [
          ProgramDay(
            day: 1,
            week: 1,
            type: WorkoutTypeCode.p,
            title: 'Upper Push',
            focus: 'Chest • Triceps',
            estimatedDurationMinutes: 30,
            isRest: false,
            isRetestMilestone: false,
            items: [WorkoutItem(exerciseId: 'push_up', sets: 3, reps: 12)],
          ),
          ProgramDay(
            day: 2,
            week: 1,
            type: WorkoutTypeCode.r,
            focus: 'Active Recovery',
            estimatedDurationMinutes: 20,
            isRest: true,
            isRetestMilestone: false,
            items: [],
          ),
        ],
      ),
      ProgramWeek(
        weekNumber: 2,
        title: 'Progression',
        days: [
          ProgramDay(
            day: 8,
            week: 2,
            type: WorkoutTypeCode.k,
            title: 'Lower Body',
            focus: 'Legs • Glutes',
            estimatedDurationMinutes: 35,
            isRest: false,
            isRetestMilestone: false,
            items: [WorkoutItem(exerciseId: 'squat', sets: 3, reps: 15)],
          ),
        ],
      ),
    ],
  );
}

void main() {
  setUpAll(() {
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  Future<void> pumpTab(
    WidgetTester tester, {
    required WorkoutProgram program,
    int selectedWeek = 1,
    ValueChanged<int>? onSelectWeek,
    ValueChanged<ProgramDay>? onDayTap,
  }) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: ProgramDetailScheduleTab(
                program: program,
                selectedWeek: selectedWeek,
                onSelectWeek: onSelectWeek ?? (_) {},
                onDayTap: onDayTap ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders weekly schedule header, week pills, and session cards', (
    tester,
  ) async {
    await pumpTab(tester, program: _sampleProgram());

    expect(find.text('Weekly Schedule'), findsOneWidget);
    expect(find.text('0/1 training days'), findsOneWidget);
    expect(find.text('W1'), findsOneWidget);
    expect(find.text('W2'), findsOneWidget);
    expect(find.text('Day 1 • Upper Push'), findsOneWidget);
    expect(find.text('Chest • Triceps • 30 min • Scheduled'), findsOneWidget);
  });

  testWidgets(
    'rest day card title is the localized rest label, not its focus',
    (tester) async {
      await pumpTab(tester, program: _sampleProgram());

      expect(find.text('Day 2 \u2022 Rest day'), findsOneWidget);
      expect(find.text('Day 2 \u2022 Active Recovery'), findsNothing);
      expect(find.text('Rest day'), findsOneWidget);
      expect(find.byIcon(Icons.self_improvement_rounded), findsOneWidget);
    },
  );

  testWidgets('selected week pill is not claimed as the current week', (
    tester,
  ) async {
    await pumpTab(tester, program: _sampleProgram(), selectedWeek: 2);

    expect(find.byIcon(Icons.check_rounded), findsNothing);
    expect(find.text('W1'), findsOneWidget);
    expect(find.text('W2'), findsOneWidget);
  });

  testWidgets('renders empty state when the selected week is out of range', (
    tester,
  ) async {
    await pumpTab(tester, program: _sampleProgram(), selectedWeek: 5);

    expect(find.text('Day 1 \u2022 Upper Push'), findsNothing);
    expect(find.text('Day 8 \u2022 Lower Body'), findsNothing);
    expect(find.text('W3'), findsNothing);
    expect(find.text('W1'), findsOneWidget);
    expect(find.text('W2'), findsOneWidget);
  });

  testWidgets('rest day is not tappable; its badge is the affordance', (
    tester,
  ) async {
    ProgramDay? tapped;

    await pumpTab(
      tester,
      program: _sampleProgram(),
      onDayTap: (day) => tapped = day,
    );

    await tester.tap(find.text('Day 2 \u2022 Rest day'));
    await tester.pumpAndSettle();

    expect(tapped, isNull);
    expect(find.byIcon(Icons.self_improvement_rounded), findsOneWidget);
  });

  testWidgets('tapping a workout session reports the workout day', (
    tester,
  ) async {
    ProgramDay? tapped;

    await pumpTab(
      tester,
      program: _sampleProgram(),
      onDayTap: (day) => tapped = day,
    );

    await tester.tap(find.text('Day 1 • Upper Push'));
    await tester.pumpAndSettle();

    expect(tapped?.day, 1);
    expect(tapped?.isRest, isFalse);
  });

  testWidgets('selecting another week pill requests that week and shows its '
      'sessions', (tester) async {
    int? selected;

    await pumpTab(
      tester,
      program: _sampleProgram(),
      onSelectWeek: (week) => selected = week,
    );

    await tester.tap(find.text('W2'));
    await tester.pumpAndSettle();

    expect(selected, 2);

    await pumpTab(tester, program: _sampleProgram(), selectedWeek: 2);

    expect(find.text('Day 8 • Lower Body'), findsOneWidget);
    expect(find.text('Day 1 • Upper Push'), findsNothing);
  });
}
