import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/core/database/app_database.dart';
import 'package:workout_app/core/theme/app_theme.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/models/program_day.dart';
import 'package:workout_app/features/program/domain/models/workout_program.dart';
import 'package:workout_app/features/program/domain/repositories/programs_repository.dart';
import 'package:workout_app/features/program/presentation/controllers/program_detail_controller.dart';
import 'package:workout_app/features/program/presentation/screens/program_detail_screen.dart';
import 'package:workout_app/i18n/strings.g.dart';

class _FakeProgramsRepository implements ProgramsRepository {
  WorkoutProgram? program;

  _FakeProgramsRepository({this.program});

  @override
  Future<List<WorkoutProgram>> fetchAllProgramsFromRemote() async =>
      program != null ? [program!] : const [];

  @override
  Future<WorkoutProgram?> fetchProgramById(String id) async => program;

  @override
  Future<WorkoutProgram?> getActiveProgram() async => program;

  @override
  List<WorkoutProgram> getAllPrograms() =>
      program != null ? [program!] : const [];

  @override
  WorkoutProgram? getProgramById(String id) => program;

  @override
  Future<bool> hasActiveProgram() async => program != null;

  @override
  Future<void> setActiveProgram(String programId) async {}
}

WorkoutProgram _sampleProgram() {
  return WorkoutProgram(
    id: 'upper_body_strength',
    title: const LocalizedString(
      id: 'Upper Body Strength',
      en: 'Upper Body Strength',
    ),
    description: const LocalizedString(
      id: 'Latihan kekuatan tubuh bagian atas.',
      en: 'Build stronger chest, back and arms.',
    ),
    category: ProgramCategory.bulking,
    difficulty: ProgramDifficulty.beginner,
    totalWeeks: 8,
    daysPerWeek: 4,
    bannerAsset: 'assets/images/coach_hero.png',
    coachPoseAsset: 'assets/images/coach_crossed_arms.png',
    weeks: const [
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
        ],
      ),
    ],
  );
}

void main() {
  setUpAll(() {
    LocaleSettings.setLocaleSync(AppLocale.en);
  });

  Widget buildSubject({
    required String programId,
    required ProgramsRepository repository,
    String? activeProgramId,
    bool hasPendingSession = false,
    Brightness brightness = Brightness.dark,
  }) {
    return ProviderScope(
      overrides: [
        programDetailControllerProvider(programId).overrideWith(
          (ref) => ProgramDetailController(
            programId: programId,
            database: AppDatabase.instance,
            repository: repository,
            loadActiveProgramIdOverride: () async => activeProgramId,
            hasPendingSessionOverride: () async => hasPendingSession,
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          home: ProgramDetailScreen(programId: programId),
        ),
      ),
    );
  }

  testWidgets('renders hero, metrics, overview tab, and switches to schedule', (
    tester,
  ) async {
    final program = _sampleProgram();

    await tester.pumpWidget(
      buildSubject(
        programId: program.id,
        repository: _FakeProgramsRepository(program: program),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(program.title.en), findsOneWidget);
    expect(find.text('${program.totalWeeks} Weeks'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Schedule (${program.totalWeeks} Wks)'), findsOneWidget);
    expect(find.text('About Program'), findsOneWidget);
    expect(find.text('How It Progresses'), findsOneWidget);
    expect(find.text("What You'll Improve"), findsOneWidget);
    expect(find.text('Equipment Needed'), findsOneWidget);
    expect(find.text('Start Program'), findsOneWidget);

    await tester.tap(find.text('Schedule (${program.totalWeeks} Wks)'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly Schedule'), findsOneWidget);
    expect(find.text('0/1 training days'), findsOneWidget);
    expect(find.text('Day 1 • Upper Push'), findsOneWidget);
  });

  testWidgets('hides bottom bar when program is already active', (
    tester,
  ) async {
    final program = _sampleProgram();

    await tester.pumpWidget(
      buildSubject(
        programId: program.id,
        repository: _FakeProgramsRepository(program: program),
        activeProgramId: program.id,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start Program'), findsNothing);
  });

  testWidgets('shows retry state when program fails to load and recovers', (
    tester,
  ) async {
    final program = _sampleProgram();
    final repo = _FakeProgramsRepository(program: null);

    await tester.pumpWidget(
      buildSubject(programId: program.id, repository: repo),
    );
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);

    repo.program = program;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text(program.title.en), findsOneWidget);
  });

  testWidgets('shows confirmation dialog when switching with pending session', (
    tester,
  ) async {
    final program = _sampleProgram();

    await tester.pumpWidget(
      buildSubject(
        programId: program.id,
        repository: _FakeProgramsRepository(program: program),
        hasPendingSession: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Program'));
    await tester.pumpAndSettle();

    expect(find.text('Switch Active Program?'), findsOneWidget);
    expect(find.text('Switch Program'), findsOneWidget);
  });

  testWidgets('renders cleanly in light mode', (tester) async {
    final program = _sampleProgram();

    await tester.pumpWidget(
      buildSubject(
        programId: program.id,
        repository: _FakeProgramsRepository(program: program),
        brightness: Brightness.light,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ProgramDetailScreen), findsOneWidget);
    expect(find.text('Start Program'), findsOneWidget);
  });
}
