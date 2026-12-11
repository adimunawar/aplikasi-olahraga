import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout_app/core/database/models/user_profile_entity.dart';
import 'package:workout_app/features/exercises/domain/models/exercise.dart';
import 'package:workout_app/features/program/domain/services/dynamic_program_generator.dart';

/// ID yang wajib ada di katalog fallback lokal. Sumber: blueprint
/// [DynamicProgramGenerator] (7 latihan tetap) + seluruh tangga progresi
/// push-up (6 varian).
const _requiredIds = <String>[
  'squat',
  'split_squat',
  'glute_bridge',
  'calf_raise',
  'doorframe_row',
  'plank',
  'mountain_climber',
  'push_up',
  'wall_push_up',
  'incline_push_up',
  'knee_push_up',
  'diamond_push_up',
  'archer_push_up',
];

void main() {
  group('assets/data/exercises.json (katalog fallback lokal)', () {
    final file = File('assets/data/exercises.json');

    test('file asset ada di proyek', () {
      expect(file.existsSync(), isTrue, reason: '${file.path} tidak ditemukan');
    });

    test('terdaftar di pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/data/exercises.json'));
    });

    test('berisi JSON valid berupa list exercise', () {
      final decoded = jsonDecode(file.readAsStringSync());
      expect(decoded, isA<List<dynamic>>());

      final list = decoded as List<dynamic>;
      expect(list, isNotEmpty);

      for (final item in list) {
        expect(item, isA<Map<String, dynamic>>());
        expect((item as Map<String, dynamic>)['id'], isA<String>());
      }
    });

    test('setiap record bisa diparse jadi Exercise', () {
      final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      final exercises = list
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList();

      for (final ex in exercises) {
        expect(ex.id, isNotEmpty);
        expect(ex.name.id, isNotEmpty);
        expect(ex.category, isNotNull);
      }
    });

    test('memuat semua ID yang dibutuhkan generator', () {
      final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      final ids = list
          .map((e) => (e as Map<String, dynamic>)['id'].toString())
          .toSet();

      for (final required in _requiredIds) {
        expect(
          ids,
          contains(required),
          reason: 'katalog fallback kehilangan ID "$required"',
        );
      }
    });

    test('ID tidak duplikat', () {
      final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      final ids = list
          .map((e) => (e as Map<String, dynamic>)['id'].toString())
          .toList();

      expect(ids.length, ids.toSet().length);
    });

    test('generator bisa membuat program lengkap dari katalog ini', () {
      final list = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      final catalog = list
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList();

      final now = DateTime(2026, 1, 5);
      for (final level in ['beginner', 'intermediate', 'advanced']) {
        final profile = UserProfileEntity(
          id: 'test-user',
          displayName: 'Test',
          age: 28,
          heightCm: 170,
          currentWeightKg: 70,
          experienceLevel: level,
          equipments: const ['none'],
          createdAt: now,
          updatedAt: now,
        );

        final generated = const DynamicProgramGenerator().generate(
          userProfile: profile,
          catalogExercises: catalog,
          startDate: now,
        );

        expect(
          generated.sessions,
          isNotEmpty,
          reason: 'generator gagal untuk level $level',
        );
      }
    });
  });
}
