import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/firebase_config.dart';
import 'core/database/database_factory_stub.dart'
    if (dart.library.js_interop) 'core/database/database_factory_web.dart'
    as database_factory;
import 'core/config/supabase_config.dart';
import 'core/database/app_database.dart';
import 'core/localization/app_locale.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_mode.dart';
import 'features/profile/presentation/reminder_scheduler.dart';
import 'i18n/strings.g.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await database_factory.configureDatabaseFactory();
  await SupabaseConfig.initialize();
  await SupabaseConfig.initializeCloudSyncConsent();
  final hasCompletedOnboarding = await _loadOnboardingState();
  final prefs = await SharedPreferences.getInstance();
  final initialLocale = loadStoredLocale(prefs);
  await applyInitialLocale(initialLocale);
  final initialThemeMode = loadStoredThemeMode(prefs) ?? kDefaultThemeMode;

  runApp(
    TranslationProvider(
      child: ProviderScope(
        overrides: [
          hasCompletedOnboardingProvider.overrideWith(
            (ref) => hasCompletedOnboarding,
          ),
          appLocaleProvider.overrideWith(
            () => AppLocaleController(initial: initialLocale),
          ),
          themeModeProvider.overrideWith(
            () => ThemeModeController(initial: initialThemeMode),
          ),
        ],
        child: const WorkoutApp(),
      ),
    ),
  );

  // Firebase is optional telemetry; do not delay the local-first UI startup.
  unawaited(FirebaseConfig.initialize());
  // Jadwalkan ulang pengingat dari preferensi tersimpan (tanpa meminta izin).
  unawaited(scheduleRemindersAtStartup());
}

/// Baca status onboarding dari database lokal.
///
/// Bila database gagal dibuka, aplikasi tetap dijalankan agar layar bisa
/// menampilkan error state yang jelas (mis. HomeErrorBanner) alih-alih layar
/// putih/force close; pengguna tidak diam-diam diberi data yang hilang saat
/// refresh.
Future<bool> _loadOnboardingState() async {
  try {
    return await AppDatabase.instance.hasCompletedOnboarding();
  } catch (error) {
    debugPrint('[main] Local database unavailable at startup: $error');
    return false;
  }
}

class WorkoutApp extends ConsumerWidget {
  const WorkoutApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: Translations.of(context).core.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: locale.flutterLocale,
      supportedLocales: AppLocaleUtils.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    );
  }
}
