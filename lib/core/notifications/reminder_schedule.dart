/// Logika murni penjadwalan pengingat: tanpa import paket notifikasi,
/// tanpa akses SharedPreferences, sehingga mudah di-unit-test di CI.
library;

/// Preferensi pengingat yang dibaca dari SharedPreferences.
///
/// Key yang dibaca sama dengan yang ditulis
/// `ProfileController.updateReminders`.
class ReminderSettings {
  /// `pref_workout_reminder`
  final bool workoutReminder;

  /// `pref_reminder_time`, format jam 12-jam seperti "08:00 PM".
  final String reminderTime;

  /// `pref_rest_day_reminder`
  final bool restDayReminder;

  /// `pref_progress_checkin`
  final bool progressCheckin;

  /// `pref_streak_reminder`
  final bool streakReminder;

  const ReminderSettings({
    required this.workoutReminder,
    required this.reminderTime,
    required this.restDayReminder,
    required this.progressCheckin,
    required this.streakReminder,
  });

  /// Default aman bila belum ada preferensi tersimpan: semua nonaktif.
  const ReminderSettings.disabled()
    : workoutReminder = false,
      reminderTime = '08:00 PM',
      restDayReminder = false,
      progressCheckin = false,
      streakReminder = false;

  /// Apakah ada setidaknya satu pengingat yang dinyalakan.
  bool get hasAnyEnabled =>
      workoutReminder || restDayReminder || progressCheckin || streakReminder;

  ReminderSettings copyWith({
    bool? workoutReminder,
    String? reminderTime,
    bool? restDayReminder,
    bool? progressCheckin,
    bool? streakReminder,
  }) {
    return ReminderSettings(
      workoutReminder: workoutReminder ?? this.workoutReminder,
      reminderTime: reminderTime ?? this.reminderTime,
      restDayReminder: restDayReminder ?? this.restDayReminder,
      progressCheckin: progressCheckin ?? this.progressCheckin,
      streakReminder: streakReminder ?? this.streakReminder,
    );
  }
}

/// Jam & menit hasil parsing `pref_reminder_time`.
class ReminderClock {
  final int hour;
  final int minute;

  const ReminderClock(this.hour, this.minute);

  @override
  bool operator ==(Object other) =>
      other is ReminderClock && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// Nama hari lowercase sesuai `ProgramWeekSchedule.weekdayNames`
/// ('monday'..'sunday').
const List<String> kReminderWeekdayNames = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// Parsing "08:00 PM" / "8:00 pm" / "20:00" menjadi [ReminderClock].
///
/// Mengembalikan null bila nilai tidak bisa dipahami, supaya pemanggil bisa
/// jatuh ke default alih-alih membuat jadwal yang salah.
ReminderClock? parseReminderTime(String raw) {
  final text = raw.trim().toUpperCase().replaceAll('.', '');
  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(text);
  if (match == null) return null;

  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final period = match.group(3);
  if (minute > 59) return null;

  if (period == null) {
    if (hour > 23) return null;
    return ReminderClock(hour, minute);
  }

  if (hour < 1 || hour > 12) return null;
  if (period == 'AM') {
    hour = hour == 12 ? 0 : hour;
  } else {
    hour = hour == 12 ? 12 : hour + 12;
  }
  return ReminderClock(hour, minute);
}

/// Satu notifikasi terjadwal yang harus dipasang.
class PlannedReminder {
  /// ID stabil per jenis pengingat + hari, supaya jadwal bisa dibatalkan
  /// ulang tanpa menggandakan notifikasi.
  final int id;
  final ReminderKind kind;
  final DateTime firstOccurrence;
  final String title;
  final String body;

  /// null = notifikasi sekali; [ReminderRepeat.daily] = setiap hari pada jam
  /// yang sama; [ReminderRepeat.weekly] = setiap minggu pada hari yang sama.
  final ReminderRepeat repeat;

  const PlannedReminder({
    required this.id,
    required this.kind,
    required this.firstOccurrence,
    required this.title,
    required this.body,
    required this.repeat,
  });

  @override
  String toString() =>
      'PlannedReminder($kind, id: $id, at: $firstOccurrence, repeat: $repeat)';
}

enum ReminderKind { workout, restDay, progressCheckin, streak }

enum ReminderRepeat { once, daily, weekly }

/// Rentang ID per jenis supaya tidak saling tabrak.
const Map<ReminderKind, int> _kindBaseId = {
  ReminderKind.workout: 100,
  ReminderKind.restDay: 200,
  ReminderKind.progressCheckin: 300,
  ReminderKind.streak: 400,
};

/// Menghitung semua notifikasi yang harus terjadwal.
///
/// - [trainingDays] berisi nama hari latihan dari jadwal onboarding
///   ('monday'..'sunday'). Jika kosong, pengingat latihan memakai semua hari.
/// - [now] adalah waktu "sekarang" untuk mencari kemunculan berikutnya.
List<PlannedReminder> buildReminderPlan({
  required ReminderSettings settings,
  required List<String> trainingDays,
  required DateTime now,
}) {
  if (!settings.hasAnyEnabled) return const [];

  final clock =
      parseReminderTime(settings.reminderTime) ??
      // Default tampilan di Profile adalah 08:00 PM.
      const ReminderClock(20, 0);

  final normalizedTrainingDays = trainingDays
      .map((day) => day.trim().toLowerCase())
      .where(kReminderWeekdayNames.contains)
      .toSet();

  final plan = <PlannedReminder>[];

  if (settings.workoutReminder) {
    final days = normalizedTrainingDays.isEmpty
        ? kReminderWeekdayNames
        : normalizedTrainingDays;
    for (final day in days) {
      final weekdayIndex = kReminderWeekdayNames.indexOf(day);
      plan.add(
        PlannedReminder(
          id: _kindBaseId[ReminderKind.workout]! + weekdayIndex,
          kind: ReminderKind.workout,
          firstOccurrence: nextWeeklyOccurrence(
            now: now,
            weekdayIndex: weekdayIndex,
            clock: clock,
          ),
          title: 'Waktunya latihan',
          body: 'Sesi latihan hari ini sudah siap. Yuk mulai!',
          repeat: ReminderRepeat.weekly,
        ),
      );
    }
  }

  if (settings.restDayReminder) {
    // Pengingat hari istirahat dikirim setiap hari pada jam yang sama; untuk
    // hari latihan, pengingat latihan di atas yang berlaku.
    for (var index = 0; index < kReminderWeekdayNames.length; index++) {
      final day = kReminderWeekdayNames[index];
      if (normalizedTrainingDays.contains(day)) continue;
      plan.add(
        PlannedReminder(
          id: _kindBaseId[ReminderKind.restDay]! + index,
          kind: ReminderKind.restDay,
          firstOccurrence: nextWeeklyOccurrence(
            now: now,
            weekdayIndex: index,
            clock: clock,
          ),
          title: 'Hari istirahat',
          body: 'Tubuh pulih lebih baik dengan istirahat. Jangan lupa stretching.',
          repeat: ReminderRepeat.weekly,
        ),
      );
    }
  }

  if (settings.progressCheckin) {
    plan.add(
      PlannedReminder(
        id: _kindBaseId[ReminderKind.progressCheckin]!,
        kind: ReminderKind.progressCheckin,
        firstOccurrence: nextDailyOccurrence(now: now, clock: clock),
        title: 'Cek progresmu',
        body: 'Catat berat badan dan lihat perkembangan latihanmu.',
        repeat: ReminderRepeat.daily,
      ),
    );
  }

  if (settings.streakReminder) {
    plan.add(
      PlannedReminder(
        id: _kindBaseId[ReminderKind.streak]!,
        kind: ReminderKind.streak,
        firstOccurrence: nextDailyOccurrence(now: now, clock: clock),
        title: 'Jaga streak kamu',
        body: 'Satu sesi hari ini cukup untuk melanjutkan streak.',
        repeat: ReminderRepeat.daily,
      ),
    );
  }

  plan.sort((a, b) => a.firstOccurrence.compareTo(b.firstOccurrence));
  return plan;
}

/// Kemunculan berikutnya untuk [weekdayIndex] (0 = monday) pada [clock],
/// selalu setelah [now].
DateTime nextWeeklyOccurrence({
  required DateTime now,
  required int weekdayIndex,
  required ReminderClock clock,
}) {
  final today = DateTime(now.year, now.month, now.day);
  // DateTime.weekday: 1 = Monday ... 7 = Sunday.
  final targetWeekday = weekdayIndex + 1;
  var delta = (targetWeekday - today.weekday) % 7;
  if (delta < 0) delta += 7;

  var candidate = DateTime(
    today.year,
    today.month,
    today.day + delta,
    clock.hour,
    clock.minute,
  );
  if (!candidate.isAfter(now)) {
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day + 7,
      clock.hour,
      clock.minute,
    );
  }
  return candidate;
}

/// Kemunculan berikutnya hari ini pada [clock], atau besok bila sudah lewat.
DateTime nextDailyOccurrence({
  required DateTime now,
  required ReminderClock clock,
}) {
  var candidate = DateTime(
    now.year,
    now.month,
    now.day,
    clock.hour,
    clock.minute,
  );
  if (!candidate.isAfter(now)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  return candidate;
}
