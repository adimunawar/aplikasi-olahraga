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

  test('default provider dan main.dart memakai kDefaultThemeMode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(kDefaultThemeMode, ThemeMode.light);
    expect(container.read(themeModeProvider), kDefaultThemeMode);

    // Default ini sama dengan default label tema di ProfileState ("Light").
    expect(themeModeLabel(kDefaultThemeMode), kThemeModeLabelLight);
  });

  test('state baru terlihat setelah pref_theme tersimpan', () async {
    final container = ProviderContainer(
      overrides: [
        themeModeProvider.overrideWith(
          () => ThemeModeController(initial: ThemeMode.light),
        ),
      ],
    );
    addTearDown(container.dispose);

    var stateWhenPrefWritten = <ThemeMode>[];
    container.listen<ThemeMode>(
      themeModeProvider,
      (_, next) => stateWhenPrefWritten.add(next),
    );

    await container
        .read(themeModeProvider.notifier)
        .setThemeMode(ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    // Persistensi dan state harus konsisten setelah operasi selesai.
    expect(prefs.getString(kThemeModePrefsKey), kThemeModeLabelDark);
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(stateWhenPrefWritten, [ThemeMode.dark]);
  });

  test('nilai tersimpan dipakai sebelum default', () async {
    SharedPreferences.setMockInitialValues({
      kThemeModePrefsKey: kThemeModeLabelSystem,
    });
    final prefs = await SharedPreferences.getInstance();
    final initial = loadStoredThemeMode(prefs) ?? kDefaultThemeMode;

    final container = ProviderContainer(
      overrides: [
        themeModeProvider.overrideWith(
          () => ThemeModeController(initial: initial),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(container.read(themeModeProvider), isNot(kDefaultThemeMode));
  });
}
