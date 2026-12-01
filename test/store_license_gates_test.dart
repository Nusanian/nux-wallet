import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/printer_settings_screen.dart';
import 'package:nux_wallet/screens/store_bestsellers_screen.dart';
import 'package:nux_wallet/screens/store_license_screen.dart';
import 'package:nux_wallet/screens/store_operators_screen.dart';
import 'package:nux_wallet/screens/store_reports_screen.dart';
import 'package:nux_wallet/screens/store_settings_screen.dart';
import 'package:nux_wallet/services/store_operators.dart';
import 'package:nux_wallet/services/store_settings.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_test_db.dart';

/// Regresi gerbang gratis Tokow (30 Nov 2026, §10): laporan
/// selain Penjualan, operator ke-2, dan pengaturan nota
/// terkunci di versi gratis — ketukan membuka paywall, bukan
/// fiturnya. Laporan Penjualan (shift) tidak diuji di sini:
/// ia dibuka lewat pemilih laporan di layar Mode Toko, bukan
/// lewat hub ini.

Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Hub laporan', () {
    testWidgets('terkunci: ketuk ubin -> dialog buka kunci, bukan laporan',
        (tester) async {
      await tester.pumpWidget(_app(const StoreReportsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(find.text('Buka Kunci Tokow'), findsWidgets);
      expect(find.byType(StoreBestsellersScreen), findsNothing);
    });

    testWidgets('berbayar: ketuk ubin -> laporan terbuka langsung',
        (tester) async {
      await tester.pumpWidget(
        _app(const StoreReportsScreen(isUnlocked: true)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(InkWell).first);
      // Layar laporan tidak pernah "settle" (muat data async +
      // animasi) — pompa secukupnya sampai transisi selesai,
      // lalu periksa tipenya ada di pohon.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(StoreBestsellersScreen), findsOneWidget);
      expect(find.text('Buka Kunci Tokow'), findsNothing);
    });
  });

  group('Operator ke-2', () {
    testWidgets('1 operator + gratis: tambah -> dialog buka kunci',
        (tester) async {
      final store = StoreOperatorStore(
        database: newTestStoreDatabase(),
      );
      // Tulis SQLite nyata WAJIB lewat runAsync — await polos
      // di badan testWidgets MENGGANTUNG (zona fake-async).
      await tester.runAsync(
        () => store.create(
          name: 'Bu Rina',
          role: storeRoleOwner,
          pin: '112233',
        ),
      );
      await tester.pumpWidget(
        _app(StoreOperatorsScreen(operatorStore: store)),
      );
      await _pumpUntilFound(tester, find.text('Bu Rina'));
      await tester.tap(find.byIcon(Icons.person_add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Buka Kunci Tokow'), findsWidgets);
    });

    testWidgets('0 operator + gratis: tambah pertama tetap boleh',
        (tester) async {
      final store = StoreOperatorStore(
        database: newTestStoreDatabase(),
      );
      await tester.pumpWidget(
        _app(StoreOperatorsScreen(operatorStore: store)),
      );
      // Jangan pumpAndSettle: selagi memuat, layar menampilkan
      // CircularProgressIndicator (animasi tak berujung) + muat
      // SQLite nyata tidak maju di bawah jam palsu. Tunggu
      // ListView-nya tampil lewat waktu nyata (runAsync).
      await _pumpUntilFound(tester, find.byType(ListView));
      await tester.tap(find.byIcon(Icons.person_add_rounded));
      // Dialog tambah operator tidak pernah "settle" di bawah
      // jam palsu — pompa secukupnya sampai dialog tampil.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      // Formulir tambah (bukan dialog kunci) yang terbuka.
      expect(find.text('Buka Kunci Tokow'), findsNothing);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });

  group('Pengaturan nota terkunci di versi gratis', () {
    testWidgets('gratis: Nama Toko + Teks Penutup nonaktif',
        (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      final store = StoreSettingsStore(database: newTestStoreDatabase());
      await tester.pumpWidget(
        _app(StoreSettingsScreen(store: store)),
      );
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Nama Toko',
        ),
      );
      final name = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Nama Toko',
        ),
      );
      final footer = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.labelText == 'Teks Penutup Struk',
        ),
      );
      expect(name.enabled, isFalse);
      expect(footer.enabled, isFalse);
      expect(
        find.text('Pengaturan nota hanya untuk Tokow berbayar — pakai bawaan.'),
        findsWidgets,
      );
    });

    testWidgets('berbayar: Nama Toko + Teks Penutup bisa diubah',
        (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      final store = StoreSettingsStore(database: newTestStoreDatabase());
      await tester.pumpWidget(
        _app(StoreSettingsScreen(store: store, isUnlocked: true)),
      );
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Nama Toko',
        ),
      );
      final name = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Nama Toko',
        ),
      );
      final footer = tester.widget<TextField>(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.labelText == 'Teks Penutup Struk',
        ),
      );
      expect(name.enabled, isTrue);
      expect(footer.enabled, isTrue);
    });
  });

  group('Buka kunci dari Pengaturan (1 Des 2026)', () {
    testWidgets('gratis: tombol tampil; ketuk -> layar lisensi terbuka',
        (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      final store = StoreSettingsStore(database: newTestStoreDatabase());
      await tester.pumpWidget(
        _app(StoreSettingsScreen(store: store)),
      );
      await _pumpUntilFound(tester, find.text('Buka Kunci Tokow'));
      await tester.tap(find.text('Buka Kunci Tokow'));
      await tester.pumpAndSettle();
      expect(find.byType(StoreLicenseScreen), findsOneWidget);
    });

    testWidgets('berbayar: tidak ada tombol Buka Kunci', (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      final store = StoreSettingsStore(database: newTestStoreDatabase());
      await tester.pumpWidget(
        _app(StoreSettingsScreen(store: store, isUnlocked: true)),
      );
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Nama Toko',
        ),
      );
      expect(find.text('Buka Kunci Tokow'), findsNothing);
    });
  });

  group('Pengaturan Printer: header/footer nota (celah 1 Des 2026)', () {
    // Layar Printer memuat pengaturan lewat SharedPreferences
    // (mock di setUp) lalu menanyakan Bluetooth lewat saluran
    // platform milik sendiri — di tes, Bluetooth dimatikan
    // supaya _load berhenti sebelum memindai perangkat.
    Future<void> mockBluetoothMati(WidgetTester tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('nux_wallet/bluetooth_klasik'),
        (call) async {
          if (call.method == 'menyala') return false;
          return null;
        },
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('nux_wallet/bluetooth_klasik/peristiwa'),
        (call) async => null,
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('nux_wallet/bluetooth_klasik'),
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('nux_wallet/bluetooth_klasik/peristiwa'),
          null,
        );
      });
    }

    TextField headerField(WidgetTester tester) =>
        tester.widget<TextField>(
          find.byWidgetPredicate(
            (w) =>
                w is TextField && w.decoration?.hintText == 'ELNUX',
          ),
        );

    TextField footerField(WidgetTester tester) =>
        tester.widget<TextField>(
          find.byWidgetPredicate(
            (w) =>
                w is TextField &&
                w.decoration?.hintText == 'Terima kasih',
          ),
        );

    testWidgets('gratis: header/footer nonaktif + alasan terkunci',
        (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      await mockBluetoothMati(tester);
      await tester.pumpWidget(
        _app(const PrinterSettingsScreen()),
      );
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.hintText == 'ELNUX',
        ),
      );
      expect(headerField(tester).enabled, isFalse);
      expect(footerField(tester).enabled, isFalse);
      expect(
        find.text(
          'Pengaturan nota hanya untuk Tokow berbayar — pakai bawaan.',
        ),
        findsWidgets,
      );
      expect(find.text('Buka Kunci Tokow'), findsOneWidget);
    });

    testWidgets('berbayar: header/footer bisa diubah', (tester) async {
      tester.view.physicalSize = const Size(800, 9000);
      addTearDown(tester.view.resetPhysicalSize);
      await mockBluetoothMati(tester);
      await tester.pumpWidget(
        _app(const PrinterSettingsScreen(isUnlocked: true)),
      );
      await _pumpUntilFound(
        tester,
        find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.hintText == 'ELNUX',
        ),
      );
      expect(headerField(tester).enabled, isTrue);
      expect(footerField(tester).enabled, isTrue);
      expect(
        find.text(
          'Pengaturan nota hanya untuk Tokow berbayar — pakai bawaan.',
        ),
        findsNothing,
      );
      expect(find.text('Buka Kunci Tokow'), findsNothing);
    });
  });
}
