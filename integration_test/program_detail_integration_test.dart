import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:workout_app/core/theme/app_theme.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/models/program_day.dart';
import 'package:workout_app/features/program/domain/models/workout_program.dart';
import 'package:workout_app/features/program/domain/repositories/programs_repository.dart';
import 'package:workout_app/features/program/presentation/controllers/program_detail_controller.dart';
import 'package:workout_app/features/program/presentation/screens/program_detail_screen.dart';

class _IntegrationProgramsRepository implements ProgramsRepository {
  final WorkoutProgram program;

  const _IntegrationProgramsRepository(this.program);

  @override
  Future<List<WorkoutProgram>> fetchAllProgramsFromRemote() async => [program];

  @override
  Future<WorkoutProgram?> fetchProgramById(String id) async => program;

  @override
  Future<WorkoutProgram?> getActiveProgram() async => null;

  @override
  List<WorkoutProgram> getAllPrograms() => [program];

  @override
  WorkoutProgram? getProgramById(String id) => program;

  @override
  Future<bool> hasActiveProgram() async => false;

  @override
  Future<void> setActiveProgram(String programId) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('navigates between Overview and Schedule tabs on ProgramDetail', (
    tester,
  ) async {
    final program = WorkoutProgram(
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          programDetailRepositoryProvider.overrideWithValue(
            _IntegrationProgramsRepository(program),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: ProgramDetailScreen(programId: program.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('About Program'), findsOneWidget);

    await tester.tap(find.text('Schedule (${program.totalWeeks} Wks)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Week 1 •'), findsOneWidget);

    await tester.tap(find.text('Overview'));
    await tester.pumpAndSettle();
    expect(find.text('About Program'), findsOneWidget);
  });
}
