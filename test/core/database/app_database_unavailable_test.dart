import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:workout_app/core/database/app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('DatabaseUnavailableException membawa pesan dan cause asli', () {
    final error = DatabaseUnavailableException('gagal', StateError('x'));

    expect(error.message, 'gagal');
    expect(error.cause, isA<StateError>());
    expect(error.toString(), contains('gagal'));
    expect(error.toString(), contains('x'));
  });

  group('AppDatabase.database gagal init', () {
    late Directory databaseDirectory;

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      databaseDirectory = await Directory.systemTemp.createTemp(
        'app_database_unavailable_test_',
      );
      await databaseFactoryFfi.setDatabasesPath(databaseDirectory.path);
    });

    tearDown(() async {
      databaseFactory = databaseFactoryFfi;
      if (databaseDirectory.existsSync()) {
        await databaseDirectory.delete(recursive: true);
      }
    });

    test('melempar DatabaseUnavailableException, bukan null', () async {
      // Rusak file database yang akan dibuka: header SQLite diganti sampah so
      // openDatabase pasti gagal, menyimulasikan IndexedDB/SQLite yang korup.
      final dbFile = File(
        p.join(databaseDirectory.path, 'home_bulking_coach.db'),
      );
      await dbFile.writeAsBytes(List<int>.filled(4096, 0xAB));

      await expectLater(
        AppDatabase.instance.database,
        throwsA(isA<DatabaseUnavailableException>()),
      );
    });

    test('pemanggil menerima error, tidak mendapat data diam-diam', () async {
      final dbFile = File(
        p.join(databaseDirectory.path, 'home_bulking_coach.db'),
      );
      await dbFile.writeAsBytes(List<int>.filled(4096, 0xAB));

      // Jalur nyata: profil dibaca saat startup. Dulu ini diam-diam
      // mengembalikan profil default dari memori yang hilang saat refresh.
      await expectLater(
        AppDatabase.instance.getUserProfile(),
        throwsA(isA<DatabaseUnavailableException>()),
      );
    });
  });
}
