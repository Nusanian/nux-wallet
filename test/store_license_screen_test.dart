import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/store_license_screen.dart';
import 'package:nux_wallet/services/store_license.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Fixture LAB yang sama dengan store_license_test.dart (keypair
// sekali pakai, kunci privat dibuang; BUKAN kunci produksi).
const _labPubKeyB64 = 'j6o+Y/FSdE6cH9uW88ptedthxNtQLoJEzNs+08+32rE=';
const _nodeId =
    '021111111111111111111111111111111111111111111111111111111111111111';
const _otherNodeId =
    '032222222222222222222222222222222222222222222222222222222222222222';
const _code =
    'QIMBL-MWLRK-73UK2-KZDC2-64LPH-C6PTT-JTWL6-URUDB-7OZMZ-YHZFD-IR55H-KVOHF-BMPHQ-WJPIQ-OCPOO-4SIYT-R655J-P7FAZ-5575Q-TBF2H-6CA';

Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

/// Buka layar lisensi dari rumah uji, tangkap nilai pop-nya.
Future<void> _openLicense(
  WidgetTester tester, {
  required String? nodeId,
  required void Function(bool?) onPop,
}) async {
  tester.view.physicalSize = const Size(800, 9000);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    _app(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final ok = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StoreLicenseScreen(
                      nodeIdHex: nodeId,
                      licenseService: StoreLicenseService(
                        publicKeyB64: _labPubKeyB64,
                      ),
                    ),
                  ),
                );
                onPop(ok);
              },
              child: const Text('Buka Lisensi'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka Lisensi'));
  await tester.pumpAndSettle();
}

/// Tunggu teks tampil (verifikasi Ed25519 async) — beri waktu
/// nyata lewat runAsync, baru pompa ulang.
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

  testWidgets('node id tampil + kode sah -> aktif -> pop true',
      (tester) async {
    bool? popped;
    await _openLicense(tester, nodeId: _nodeId, onPop: (v) => popped = v);

    // ID dompet terlihat (layar pertama yang menampilkannya).
    expect(find.text(_nodeId), findsOneWidget);
    expect(find.text('Salin'), findsOneWidget);

    await tester.enterText(find.byType(TextField), _code);
    await tester.tap(find.text('Aktifkan'));
    await _pumpUntilFound(tester, find.text('Lisensi aktif — Tokow terbuka.'));

    // Kode tersimpan (gerbang memeriksanya lagi tiap buka Tokow).
    final saved = await StoreLicenseService(
      publicKeyB64: _labPubKeyB64,
    ).loadCode();
    expect(saved, _code);

    await tester.tap(find.text('Buka Tokow'));
    await tester.pumpAndSettle();
    expect(popped, isTrue);
  });

  testWidgets('kode dompet lain -> ditolak, tetap di paywall',
      (tester) async {
    bool? popped;
    await _openLicense(
      tester,
      nodeId: _otherNodeId,
      onPop: (v) => popped = v,
    );

    await tester.enterText(find.byType(TextField), _code);
    await tester.tap(find.text('Aktifkan'));
    await _pumpUntilFound(
      tester,
      find.text(
        'Kode tidak cocok dengan dompet ini — kode terikat pada ID dompet pembeli.',
      ),
    );
    expect(find.text('Buka Tokow'), findsNothing);
    expect(popped, isNull);
  });

  testWidgets('cara beli menampilkan email kontak TIM',
      (tester) async {
    await _openLicense(tester, nodeId: _nodeId, onPop: (_) {});
    expect(find.textContaining('taobotapp@gmail.com'), findsOneWidget);
  });

  testWidgets('dompet belum jalan -> kolom nonaktif + penjelasan',
      (tester) async {
    bool? popped;
    await _openLicense(tester, nodeId: null, onPop: (v) => popped = v);

    expect(
      find.text(
        'Dompet belum berjalan — buka ELNUX sampai dompet aktif, lalu kembali ke sini.',
      ),
      findsOneWidget,
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
    expect(popped, isNull);
  });
}
