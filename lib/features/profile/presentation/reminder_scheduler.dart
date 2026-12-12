import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/notifications/reminder_notification_service.dart';

/// Service notifikasi pengingat. Di web semua operasi adalah no-op.
final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>(
      (ref) => ReminderNotificationService(),
    );

/// Menjadwalkan ulang pengingat dari preferensi yang sudah tersimpan.
///
/// Kegagalan di sini tidak boleh menghentikan alur utama aplikasi.
Future<List<int>> syncStoredReminders({
  required ReminderNotificationService service,
  required SharedPreferences prefs,
  List<String> trainingDays = const [],
}) async {
  return service.syncReminders(
    settings: readReminderSettings(prefs),
    trainingDays: trainingDays,
  );
}

/// Dipanggil saat app start setelah UI tampil.
///
/// Hanya menjadwalkan; TIDAK meminta izin (permission hanya boleh diminta
/// setelah interaksi pengguna). Kegagalan DB atau notifikasi tidak boleh
/// menghentikan app.
Future<void> scheduleRemindersAtStartup({
  ReminderNotificationService? service,
}) async {
  if (kIsWeb) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    final settings = readReminderSettings(prefs);
    if (!settings.hasAnyEnabled) return;

    var trainingDays = const <String>[];
    try {
      final profile = await AppDatabase.instance.getUserProfile();
      trainingDays = profile.availableDays;
    } catch (error) {
      debugPrint('[Reminder] Jadwal profil tidak tersedia: $error');
    }

    await (service ?? ReminderNotificationService()).syncReminders(
      settings: settings,
      trainingDays: trainingDays,
    );
  } catch (error) {
    debugPrint('[Reminder] Gagal menjadwalkan pengingat saat startup: $error');
  }
}
