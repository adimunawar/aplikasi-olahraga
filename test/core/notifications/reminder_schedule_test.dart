import 'package:flutter_test/flutter_test.dart';

import 'package:workout_app/core/notifications/reminder_schedule.dart';

void main() {
  group('parseReminderTime', () {
    test('mengubah "08:00 PM" menjadi 20:00', () {
      expect(parseReminderTime('08:00 PM'), const ReminderClock(20, 0));
    });

    test('mengubah "8:00 pm" menjadi 20:00 (case insensitive)', () {
      expect(parseReminderTime('8:00 pm'), const ReminderClock(20, 0));
    });

    test('mengubah format 24 jam "20:00" menjadi 20:00', () {
      expect(parseReminderTime('20:00'), const ReminderClock(20, 0));
    });

    test('mengubah "12:00 AM" menjadi 00:00', () {
      expect(parseReminderTime('12:00 AM'), const ReminderClock(0, 0));
    });

    test('mengubah "12:00 PM" menjadi 12:00', () {
      expect(parseReminderTime('12:00 PM'), const ReminderClock(12, 0));
    });

    test('mengembalikan null untuk nilai tak valid', () {
      expect(parseReminderTime('abc'), isNull);
      expect(parseReminderTime('25:00'), isNull);
      expect(parseReminderTime('08:60'), isNull);
      expect(parseReminderTime(''), isNull);
    });
  });

  group('ReminderSettings.hasAnyEnabled', () {
    test('false bila semuanya mati', () {
      expect(ReminderSettings.disabled().hasAnyEnabled, isFalse);
    });

    test('true bila ada yang nyala', () {
      expect(
        ReminderSettings.disabled()
            .copyWith(workoutReminder: true)
            .hasAnyEnabled,
        isTrue,
      );
    });
  });

  group('buildReminderPlan', () {
    final now = DateTime(2026, 11, 2, 10, 0); // Senin 10:00

    test('mengembalikan kosong bila tidak ada pengingat yang nyala', () {
      final plan = buildReminderPlan(
        settings: ReminderSettings.disabled(),
        trainingDays: const ['monday', 'wednesday'],
        now: now,
      );
      expect(plan, isEmpty);
    });

    test('jadwalkan latihan pada hari latihan yang dipilih', () {
      final settings = ReminderSettings.disabled().copyWith(
        workoutReminder: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const ['monday', 'wednesday'],
        now: now,
      );

      final workout = plan
          .where((r) => r.kind == ReminderKind.workout)
          .toList();
      expect(workout.length, 2);
      // Senin dan Rabu 20:00 (belum lewat soal now = 10:00)
      expect(
        workout.any((r) => r.id == 100 && r.repeat == ReminderRepeat.weekly),
        isTrue,
      );
      expect(
        workout.any((r) => r.id == 102 && r.repeat == ReminderRepeat.weekly),
        isTrue,
      );
    });

    test('latihan pakai semua hari bila trainingDays kosong', () {
      final settings = ReminderSettings.disabled().copyWith(
        workoutReminder: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const [],
        now: now,
      );
      final workout = plan
          .where((r) => r.kind == ReminderKind.workout)
          .toList();
      expect(workout.length, 7);
    });

    test('jadwalkan hari istirahat pada hari non-latihan', () {
      final settings = ReminderSettings.disabled().copyWith(
        restDayReminder: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const ['monday'],
        now: now,
      );
      final rest = plan.where((r) => r.kind == ReminderKind.restDay).toList();
      expect(rest.length, 6);
      expect(rest.every((r) => r.repeat == ReminderRepeat.weekly), isTrue);
    });

    test('progress checkin harian', () {
      final settings = ReminderSettings.disabled().copyWith(
        progressCheckin: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const [],
        now: now,
      );
      final checkin = plan
          .where((r) => r.kind == ReminderKind.progressCheckin)
          .toList();
      expect(checkin.length, 1);
      expect(checkin.first.repeat, ReminderRepeat.daily);
    });

    test('streak harian', () {
      final settings = ReminderSettings.disabled().copyWith(
        streakReminder: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const [],
        now: now,
      );
      final streak = plan.where((r) => r.kind == ReminderKind.streak).toList();
      expect(streak.length, 1);
      expect(streak.first.repeat, ReminderRepeat.daily);
    });

    test('urutan menurut waktu kemunculan', () {
      final settings = ReminderSettings.disabled().copyWith(
        workoutReminder: true,
        progressCheckin: true,
        reminderTime: '08:00 PM',
      );
      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: const ['monday'],
        now: now,
      );
      final times = plan.map((r) => r.firstOccurrence).toList();
      for (var i = 0; i < times.length - 1; i++) {
        expect(
          times[i].isBefore(times[i + 1]) || times[i] == times[i + 1],
          isTrue,
        );
      }
    });
  });

  group('nextWeeklyOccurrence', () {
    test('hari ini bila waktu belum lewat', () {
      final now = DateTime(2026, 11, 2, 10, 0); // Senin
      final result = nextWeeklyOccurrence(
        now: now,
        weekdayIndex: 0, // monday
        clock: const ReminderClock(20, 0),
      );
      expect(result, DateTime(2026, 11, 2, 20, 0));
    });

    test('besok hari jika waktu sudah lewat', () {
      final now = DateTime(2026, 11, 2, 21, 0); // Senin 21:00
      final result = nextWeeklyOccurrence(
        now: now,
        weekdayIndex: 0, // monday
        clock: const ReminderClock(20, 0),
      );
      expect(result, DateTime(2026, 11, 9, 20, 0));
    });
  });

  group('nextDailyOccurrence', () {
    test('hari ini bila waktu belum lewat', () {
      final now = DateTime(2026, 11, 2, 10, 0);
      final result = nextDailyOccurrence(
        now: now,
        clock: const ReminderClock(20, 0),
      );
      expect(result, DateTime(2026, 11, 2, 20, 0));
    });

    test('besok jika waktu sudah lewat', () {
      final now = DateTime(2026, 11, 2, 21, 0);
      final result = nextDailyOccurrence(
        now: now,
        clock: const ReminderClock(20, 0),
      );
      expect(result, DateTime(2026, 11, 3, 20, 0));
    });
  });
}
