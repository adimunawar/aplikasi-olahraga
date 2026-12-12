import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Key SharedPreferences untuk menyimpan pilihan tema pengguna.
const kThemeModePrefsKey = 'pref_theme';

/// Label tema yang dipakai pada pengaturan profil.
const kThemeModeLabelLight = 'Light';
const kThemeModeLabelDark = 'Dark';
const kThemeModeLabelSystem = 'System Default';

/// Tema default saat pengguna belum pernah memilih tema.
///
/// Satu-satunya sumber default: dipakai oleh [ThemeModeController.build],
/// `main.dart`, dan juga cocok dengan default `ProfileState.theme`
/// ("Light"), supaya startup dan halaman Profile tidak berbeda.
const ThemeMode kDefaultThemeMode = ThemeMode.light;

/// Tema aktif aplikasi.
///
/// Semua perubahan tema harus lewat provider ini agar pilihan pengguna
/// langsung dipakai oleh aplikasi tanpa perlu restart.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  ThemeModeController({this.initial});

  /// Tema awal saat aplikasi dibuka (dibaca dari SharedPreferences).
  final ThemeMode? initial;

  @override
  ThemeMode build() => initial ?? kDefaultThemeMode;

  /// Ganti tema aplikasi lalu simpan pilihannya.
  ///
  /// Simpan ke SharedPreferences lebih dulu, baru ubah [state]. Bila
  /// penyimpanan gagal, state tidak berubah sehingga UI tidak menampilkan
  /// tema yang tidak akan bertahan setelah restart (tidak ada split state).
  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kThemeModePrefsKey, themeModeLabel(mode));

    state = mode;
  }

  /// Ganti tema dari label yang dipakai pengaturan profil
  /// ("Light", "Dark", atau "System Default").
  Future<void> setThemeModeFromLabel(String label) =>
      setThemeMode(themeModeFromLabel(label));
}

/// Ubah label tema pada pengaturan profil menjadi [ThemeMode].
///
/// Label yang tidak dikenal (atau kosong) berarti "System Default",
/// yaitu mengikuti setelan tema sistem operasi.
ThemeMode themeModeFromLabel(String label) {
  final normalized = label.trim().toLowerCase();
  if (normalized == kThemeModeLabelLight.toLowerCase()) return ThemeMode.light;
  if (normalized == kThemeModeLabelDark.toLowerCase()) return ThemeMode.dark;
  return ThemeMode.system;
}

/// Ubah [ThemeMode] menjadi label yang dipakai pengaturan profil.
String themeModeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.light => kThemeModeLabelLight,
  ThemeMode.dark => kThemeModeLabelDark,
  ThemeMode.system => kThemeModeLabelSystem,
};

/// Baca tema tersimpan. Dipanggil di `main()` sebelum `runApp`.
///
/// Mengembalikan `null` bila belum ada pilihan tema yang tersimpan,
/// supaya pemanggil bisa memakai nilai lain sebagai cadangan.
ThemeMode? loadStoredThemeMode(SharedPreferences prefs) {
  final stored = prefs.getString(kThemeModePrefsKey);
  if (stored == null || stored.isEmpty) return null;
  return themeModeFromLabel(stored);
}
