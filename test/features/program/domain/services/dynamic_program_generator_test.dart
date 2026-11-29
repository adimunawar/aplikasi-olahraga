import 'package:flutter_test/flutter_test.dart';
import 'package:workout_app/core/database/models/user_profile_entity.dart';
import 'package:workout_app/features/program/domain/services/dynamic_program_generator.dart';

import 'mock_exercise_factory.dart';

void main() {
  late DynamicProgramGenerator generator;
  final catalog = getStandardMockCatalog();

  setUp(() {
    generator = const DynamicProgramGenerator();
  });

  UserProfileEntity createTestProfile({
    String goal = 'muscle_gain',
    int weeklyFrequency = 4,
    int durationMin = 45,
    String experienceLevel = 'beginner',
    List<String> equipments = const ['bodyweight'],
  }) {
    return UserProfileEntity(
      id: 'test_user_1',
      displayName: 'Adi',
      age: 28,
      heightCm: 170.0,
      currentWeightKg: 75.0,
      targetWeightKg: 82.0,
      targetTimeframeWeeks: 12,
      goal: goal,
      experienceLevel: experienceLevel,
      preferredDaysPerWeek: weeklyFrequency,
      weeklyFrequency: weeklyFrequency,
      preferredDurationMin: durationMin,
      availableDays: const ['monday', 'tuesday', 'thursday', 'friday'],
      equipments: equipments,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  group('DynamicProgramGenerator - Prioritas P0 (Frequency & Precision)', () {
    test('Generates 12 weeks x 2 sessions for 2-day frequency', () {
      final profile = createTestProfile(weeklyFrequency: 2);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.sessions.length, equals(24));
      expect(result.program.weeklyFrequency, equals(2));
      expect(result.program.durationWeeks, equals(12));
    });

    test('Generates 12 weeks x 3 sessions for 3-day frequency', () {
      final profile = createTestProfile(weeklyFrequency: 3);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.sessions.length, equals(36));
      expect(result.program.weeklyFrequency, equals(3));
    });

    test('Generates 12 weeks x 4 sessions for 4-day frequency', () {
      final profile = createTestProfile(weeklyFrequency: 4);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.sessions.length, equals(48));
      expect(result.program.weeklyFrequency, equals(4));
    });

    test('Generates 12 weeks x 5 sessions for 5-day frequency (Fix Audit Finding #2)', () {
      final profile = createTestProfile(weeklyFrequency: 5);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.sessions.length, equals(60));
      expect(result.program.weeklyFrequency, equals(5));
    });

    test('Generates 12 weeks x 6 sessions for 6-day frequency', () {
      final profile = createTestProfile(weeklyFrequency: 6);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.sessions.length, equals(72));
      expect(result.program.weeklyFrequency, equals(6));
    });

    test('Applies progressive week phases across the program', () {
      final profile = createTestProfile(
        weeklyFrequency: 4,
        experienceLevel: 'beginner',
      );
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      final week1Day1 = result.sessions.firstWhere(
        (s) => s.session.dayNumber == 1,
      );
      final week5Day1 = result.sessions.firstWhere(
        (s) => s.session.dayNumber == (4 * 7) + 1,
      );
      final week9Day1 = result.sessions.firstWhere(
        (s) => s.session.dayNumber == (8 * 7) + 1,
      );
      final week12Day1 = result.sessions.firstWhere(
        (s) => s.session.dayNumber == (11 * 7) + 1,
      );

      expect(week1Day1.session.focusLabel, contains('Foundation'));
      expect(week5Day1.session.focusLabel, contains('Progressive Build'));
      expect(week9Day1.session.focusLabel, contains('Peak Intensity'));
      expect(week12Day1.session.focusLabel, contains('Deload & Retest'));

      final w1Sets = week1Day1.exercises.first.prescription.targetSets;
      final w5Sets = week5Day1.exercises.first.prescription.targetSets;
      final w12Sets = week12Day1.exercises.first.prescription.targetSets;
      expect(w5Sets, greaterThan(w1Sets));
      expect(w12Sets, lessThan(w5Sets));
    });
  });

  group('DynamicProgramGenerator - Goal-Based Naming & Program Meta', () {
    test('Goal muscle_gain / bulking maps to Bulking Program', () {
      final profile = createTestProfile(goal: 'muscle_gain');
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.program.name, equals('Bulking Program'));
    });

    test('Goal fat_loss / cut maps to Fat Loss & Conditioning', () {
      final profile = createTestProfile(goal: 'fat_loss');
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.program.name, equals('Fat Loss & Conditioning'));
    });

    test('Goal maintain maps to Maintain & Stay Fit', () {
      final profile = createTestProfile(goal: 'maintain');
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      expect(result.program.name, equals('Maintain & Stay Fit'));
    });
  });

  group(
    'DynamicProgramGenerator - Experience Level & Progression Baseline',
    () {
      test('Beginner level defaults to knee_push_up baseline', () {
        final profile = createTestProfile(experienceLevel: 'beginner');
        final result = generator.generate(
          userProfile: profile,
          catalogExercises: catalog,
        );

        final firstSession = result.sessions.first;
        final hasKneePushUp = firstSession.exercises.any(
          (e) => e.exercise.id == 'knee_push_up',
        );
        expect(hasKneePushUp, isTrue);
      });

      test('Intermediate level defaults to push_up baseline', () {
        final profile = createTestProfile(experienceLevel: 'intermediate');
        final result = generator.generate(
          userProfile: profile,
          catalogExercises: catalog,
        );

        final firstSession = result.sessions.first;
        final hasPushUp = firstSession.exercises.any(
          (e) => e.exercise.id == 'push_up',
        );
        expect(hasPushUp, isTrue);
      });

      test('Advanced level defaults to diamond_push_up baseline', () {
        final profile = createTestProfile(experienceLevel: 'advanced');
        final result = generator.generate(
          userProfile: profile,
          catalogExercises: catalog,
        );

        final firstSession = result.sessions.first;
        final hasDiamond = firstSession.exercises.any(
          (e) => e.exercise.id == 'diamond_push_up',
        );
        expect(hasDiamond, isTrue);
      });
    },
  );

  group('DynamicProgramGenerator - Prescription Validity', () {
    test('All generated exercises have valid sets, reps, and rest', () {
      final profile = createTestProfile(weeklyFrequency: 4);
      final result = generator.generate(
        userProfile: profile,
        catalogExercises: catalog,
      );

      for (final session in result.sessions) {
        expect(session.exercises.isNotEmpty, isTrue);
        for (final exerciseDetail in session.exercises) {
          expect(exerciseDetail.prescription.targetSets, greaterThan(0));
          expect(exerciseDetail.prescription.minReps, greaterThan(0));
          expect(exerciseDetail.prescription.restSeconds, greaterThan(0));
        }
      }
    });
  });

  group('DynamicProgramGenerator - Catalog Validation', () {
    test('Rejects an empty exercise catalog', () {
      final profile = createTestProfile();

      expect(
        () => generator.generate(
          userProfile: profile,
          catalogExercises: const [],
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('Rejects a required exercise missing from the catalog', () {
      final profile = createTestProfile(experienceLevel: 'beginner');
      final incompleteCatalog = catalog
          .where((exercise) => exercise.id != 'knee_push_up')
          .toList();

      expect(
        () => generator.generate(
          userProfile: profile,
          catalogExercises: incompleteCatalog,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            contains('knee_push_up'),
          ),
        ),
      );
    });
  });

  group('DynamicProgramGenerator - Catalog Validation', () {
    test('Rejects an empty exercise catalog', () {
      final profile = createTestProfile();

      expect(
        () => generator.generate(
          userProfile: profile,
          catalogExercises: const [],
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('Rejects a required exercise missing from the catalog', () {
      final profile = createTestProfile(experienceLevel: 'beginner');
      final incompleteCatalog = catalog
          .where((exercise) => exercise.id != 'knee_push_up')
          .toList();

      expect(
        () => generator.generate(
          userProfile: profile,
          catalogExercises: incompleteCatalog,
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message.toString(),
            'message',
            contains('knee_push_up'),
          ),
        ),
      );
    });
  });
}
