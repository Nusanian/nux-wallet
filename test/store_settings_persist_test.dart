import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/store_settings_screen.dart';
import 'package:nux_wallet/services/store_settings.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_test_db.dart';

/// Regresi temuan NUX 30 Nov 2026 (Tokow): saklar program poin
/// yang dimatikan "aktif lagi dengan sendirinya", dan metode
/// bayar yang ditambah "tidak bertambah di halaman pembayaran".
///
/// Akar (diukur, bukan ditebak): kedua perubahan itu hanya
/// hidup di state layar — tersimpan ke SQLite HANYA bila
/// tombol Simpan ditekan. Keluar lewat tombol kembali (tanpa
/// Simpan) membuangnya diam-diam; buka ulang membaca nilai
/// lama dari simpanan (poin aktif, metode lama).
///
/// Perilaku sekarang: saklar & metode bayar disimpan SEGERA
/// saat diubah (baca simpanan terakhir → ubah satu field →
/// tulis kembali, berantai); isian teks/angka tetap lewat
/// Simpan. Tes ini meniru persis alur NUX: buka Pengaturan,
/// ubah, keluar TANPA Simpan, baca ulang simpanan — perubahan
/// harus ada.
Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

/// Tunggu konten tampil: muat SQLite FFI adalah I/O nyata
/// yang tidak maju di bawah jam palsu pump — beri waktu
/// NYATA lewat runAsync, baru pompa ulang. Batas 5 detik;
/// gagal tegas bila konten tak kunjung tampil.
Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('konten tidak tampil: $finder');
}

/// Beri waktu nyata agar tulis-segera SQLite selesai.
Future<void> _waitForPersist(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pump();
}

/// Buka Pengaturan dari halaman rumah uji (supaya ada tombol
/// kembali — layar yang dipompa sebagai home tidak punya).
Future<void> _openSettings(
  WidgetTester tester,
  StoreSettingsStore store,
) async {
  // Permukaan tes lebih tinggi dari layar bawaan 800x600 supaya
  // SEMUA baris ListView (termasuk saklar nomor tag + kolom
  // metode bayar di bawah lipatan) ikut dibangun — ListView
  // malas membangun anak di luar viewport, jadi finder tak bisa
  // menemukan yang belum ada ("No element"). 3000 logis
  // menampung seluruh isi layar ini.
  tester.view.physicalSize = const Size(800, 9000);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StoreSettingsScreen(store: store),
                ),
              ),
              child: const Text('Buka Pengaturan'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka Pengaturan'));
  await _pumpUntilFound(tester, find.text('Program Poin Nusan Aktif'));
  // Teks sudah ada SEBELUM transisi dorong halaman selesai
  // (halaman masuk sambil bergeser) — pompa sampai transisi
  // 300ms tuntas, kalau tidak ketukan mendarat di koordinat
  // tengah jalan dan saklar tak kena hit-test.
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  group('simpan-segera pengaturan toko', () {
    testWidgets('saklar poin OFF bertahan walau keluar tanpa Simpan',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final store = StoreSettingsStore(database: db);
      await _openSettings(tester, store);
      expect(tester.takeException(), isNull);
      // Saklar pertama di layar = program poin (kedua = nomor tag).
      expect(tester.widget<Switch>(find.byType(Switch).at(0)).value, isTrue);
      await tester.tap(find.byType(Switch).at(0));
      await _waitForPersist(tester);
      expect(
        tester.widget<Switch>(find.byType(Switch).at(0)).value,
        isFalse,
      );
      // Keluar TANPA menekan Simpan — tombol kembali sistem,
      // persis alur laporan NUX.
      tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await _waitForPersist(tester);
      final loaded = (await tester.runAsync(() => store.load()))!;
      expect(loaded.pointsEnabled, isFalse);
    });

    testWidgets('metode bayar baru bertahan walau keluar tanpa Simpan',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final store = StoreSettingsStore(database: db);
      await _openSettings(tester, store);
      expect(tester.takeException(), isNull);
      final methodField = find.byWidgetPredicate(
        (w) =>
            w is TextField && w.decoration?.labelText == 'Nama Metode Baru',
      );
      await tester.enterText(methodField, 'Transfer Bank');
      await tester.tap(find.text('Tambah'));
      await _waitForPersist(tester);
      expect(find.text('Transfer Bank'), findsOneWidget);
      tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await _waitForPersist(tester);
      final loaded2 = (await tester.runAsync(() => store.load()))!;
      expect(loaded2.paymentMethods, contains('Transfer Bank'));
    });

    testWidgets('saklar nomor tag OFF bertahan walau keluar tanpa Simpan',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final store = StoreSettingsStore(database: db);
      await _openSettings(tester, store);
      expect(tester.takeException(), isNull);
      expect(find.text('Tampilkan Nomor Tag di Struk'), findsOneWidget);
      // Saklar ketiga di layar = tampilkan nomor tag
      // (pertama program poin, kedua pajak).
      expect(tester.widget<Switch>(find.byType(Switch).at(2)).value, isTrue);
      await tester.tap(find.byType(Switch).at(2));
      await _waitForPersist(tester);
      tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await _waitForPersist(tester);
      final loaded3 = (await tester.runAsync(() => store.load()))!;
      expect(loaded3.showTokenNumber, isFalse);
    });

    testWidgets('saklar pajak ON bertahan walau keluar tanpa Simpan',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final store = StoreSettingsStore(database: db);
      await _openSettings(tester, store);
      expect(tester.takeException(), isNull);
      expect(find.text('Pajak Aktif (bawaan tiap nota)'), findsOneWidget);
      // Saklar kedua di layar = pajak (bawaan mati).
      expect(tester.widget<Switch>(find.byType(Switch).at(1)).value, isFalse);
      await tester.tap(find.byType(Switch).at(1));
      await _waitForPersist(tester);
      expect(
        tester.widget<Switch>(find.byType(Switch).at(1)).value,
        isTrue,
      );
      tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await _waitForPersist(tester);
      final loaded = (await tester.runAsync(() => store.load()))!;
      expect(loaded.taxEnabled, isTrue);
    });

    testWidgets('tarif pajak tersimpan lewat Simpan', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final store = StoreSettingsStore(database: db);
      await _openSettings(tester, store);
      expect(tester.takeException(), isNull);
      final rateField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.labelText == 'Tarif Pajak',
      );
      expect(rateField, findsOneWidget);
      await tester.enterText(rateField, '10');
      await tester.tap(find.text('Simpan Pengaturan'));
      await tester.pump(const Duration(milliseconds: 500));
      await _waitForPersist(tester);
      final loaded = (await tester.runAsync(() => store.load()))!;
      expect(loaded.taxRatePercent, 10);
    });
  });
}
