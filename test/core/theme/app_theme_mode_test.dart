import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workout_app/core/theme/app_theme_mode.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('themeModeFromLabel memetakan label pengaturan profil', () {
    expect(themeModeFromLabel('Light'), ThemeMode.light);
    expect(themeModeFromLabel('Dark'), ThemeMode.dark);
    expect(themeModeFromLabel('System Default'), ThemeMode.system);
    expect(themeModeFromLabel('system default'), ThemeMode.system);
    expect(themeModeFromLabel(''), ThemeMode.system);
    expect(themeModeFromLabel('Tidak Dikenal'), ThemeMode.system);
  });

  test('loadStoredThemeMode null bila belum ada pilihan tersimpan', () async {
    final prefs = await SharedPreferences.getInstance();
    expect(loadStoredThemeMode(prefs), isNull);
  });

  test('loadStoredThemeMode membaca pref_theme yang tersimpan', () async {
    SharedPreferences.setMockInitialValues({kThemeModePrefsKey: 'Dark'});
    final prefs = await SharedPreferences.getInstance();
    expect(loadStoredThemeMode(prefs), ThemeMode.dark);
  });

  test('setThemeMode memperbarui state dan menyimpan pref_theme', () async {
    final container = ProviderContainer(
      overrides: [
        themeModeProvider.overrideWith(
          () => ThemeModeController(initial: ThemeMode.light),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.light);

    await container
        .read(themeModeProvider.notifier)
        .setThemeModeFromLabel('System Default');

    expect(container.read(themeModeProvider), ThemeMode.system);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kThemeModePrefsKey), 'System Default');
  });
}
