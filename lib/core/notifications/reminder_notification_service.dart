import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_schedule.dart';

/// Key SharedPreferences yang sudah ditulis `ProfileController.updateReminders`.
const kPrefWorkoutReminder = 'pref_workout_reminder';
const kPrefReminderTime = 'pref_reminder_time';
const kPrefRestDayReminder = 'pref_rest_day_reminder';
const kPrefProgressCheckin = 'pref_progress_checkin';
const kPrefStreakReminder = 'pref_streak_reminder';

/// Channel notifikasi Android.
const _reminderChannelId = 'hwc_reminders';
const _reminderChannelName = 'Pengingat Latihan';

/// Membaca [ReminderSettings] dari SharedPreferences.
ReminderSettings readReminderSettings(SharedPreferences prefs) {
  // Default selaras dengan tampilan Profile (reminder mati, 08:00 PM).
  const fallback = ReminderSettings.disabled();
  return ReminderSettings(
    workoutReminder:
        prefs.getBool(kPrefWorkoutReminder) ?? fallback.workoutReminder,
    reminderTime: prefs.getString(kPrefReminderTime) ?? fallback.reminderTime,
    restDayReminder:
        prefs.getBool(kPrefRestDayReminder) ?? fallback.restDayReminder,
    progressCheckin:
        prefs.getBool(kPrefProgressCheckin) ?? fallback.progressCheckin,
    streakReminder:
        prefs.getBool(kPrefStreakReminder) ?? fallback.streakReminder,
  );
}

/// Menjadwalkan pengingat lokal dari preferensi pengguna.
///
/// Web tidak mendukung notifikasi terjadwal di browser dan permission tidak
/// boleh diminta otomatis, jadi seluruh operasi dilewati di web agar app web
/// tetap jalan tanpa crash.
class ReminderNotificationService {
  ReminderNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    Future<void> Function()? initializeTimeZones,
    Future<tz.Location> Function()? resolveLocation,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _initializeTimeZones =
           initializeTimeZones ?? _defaultInitializeTimeZones,
       _resolveLocation = resolveLocation ?? _defaultResolveLocation;

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<void> Function() _initializeTimeZones;
  final Future<tz.Location> Function() _resolveLocation;

  bool _initialized = false;

  static Future<void> _defaultInitializeTimeZones() async {
    tz_data.initializeTimeZones();
  }

  static Future<tz.Location> _defaultResolveLocation() async {
    // Android memakai zona waktu perangkat untuk jadwal lokal.
    return tz.local;
  }

  /// Inisialisasi plugin + zona waktu. Tidak melakukan apa pun di web.
  Future<bool> initialize() async {
    if (kIsWeb) return false;
    if (_initialized) return true;

    try {
      await _initializeTimeZones();
      final location = await _resolveLocation();
      tz.setLocalLocation(location);

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
          macOS: darwinSettings,
        ),
      );
      _initialized = true;
      return true;
    } catch (error) {
      debugPrint('[ReminderNotificationService] init gagal: $error');
      return false;
    }
  }

  /// Minta izin notifikasi Android 13+.
  ///
  /// Hanya dipanggil dari interaksi pengguna (mis. saat menyimpan pengaturan
  /// pengingat), tidak pernah otomatis saat startup.
  Future<bool> requestPermissionIfNeeded() async {
    if (kIsWeb) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return false;
      return await android.requestNotificationsPermission() ?? true;
    } catch (error) {
      debugPrint('[ReminderNotificationService] izin gagal: $error');
      return false;
    }
  }

  /// Batalkan lalu jadwalkan ulang seluruh pengingat sesuai [settings].
  Future<List<int>> syncReminders({
    required ReminderSettings settings,
    required List<String> trainingDays,
    DateTime? now,
  }) async {
    if (kIsWeb) return const [];
    if (!await initialize()) return const [];

    try {
      for (final id in _scheduledIds) {
        await _plugin.cancel(id: id);
      }
      _scheduledIds = const [];

      final plan = buildReminderPlan(
        settings: settings,
        trainingDays: trainingDays,
        now: now ?? DateTime.now(),
      );
      if (plan.isEmpty) return const [];

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          _reminderChannelName,
          channelDescription: 'Pengingat latihan, istirahat, dan cek progres',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );

      for (final reminder in plan) {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: _toTz(reminder.firstOccurrence),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: _matchComponents(reminder.repeat),
        );
      }
      _scheduledIds = plan.map((r) => r.id).toList(growable: false);
      return _scheduledIds;
    } catch (error) {
      // Notifikasi adalah fitur pendukung: kegagalan di sini tidak boleh
      // menjatuhkan alur utama aplikasi.
      debugPrint('[ReminderNotificationService] sync gagal: $error');
      return const [];
    }
  }

  /// ID yang terakhir sukses dijadwalkan oleh proses ini.
  List<int> get scheduledIds => _scheduledIds;
  List<int> _scheduledIds = const [];

  DateTimeComponents? _matchComponents(ReminderRepeat repeat) {
    return switch (repeat) {
      ReminderRepeat.once => null,
      ReminderRepeat.daily => DateTimeComponents.time,
      ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
    };
  }

  tz.TZDateTime _toTz(DateTime dateTime) {
    return tz.TZDateTime(
      tz.local,
      dateTime.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
    );
  }
}
