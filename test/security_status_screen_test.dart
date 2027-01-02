import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/security_status_screen.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _nodeId =
    '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

class _FakeLspService extends LspService {
  bool running;
  OnchainOverview overview;
  BigInt lightningMsat;

  _FakeLspService({
    this.running = true,
    OnchainOverview? overview,
    BigInt? lightningMsat,
  }) : overview =
           overview ??
           (
             totalSats: BigInt.from(250000000),
             spendableSats: BigInt.from(250000000),
             timelockSats: BigInt.zero,
             closingSats: BigInt.zero,
             timelockHeight: null,
           ),
       lightningMsat =
           lightningMsat ?? BigInt.from(1750) * BigInt.from(100000000000);

  @override
  bool get isRunning => running;

  @override
  Future<OnchainOverview> getOnchainOverview() async => overview;

  @override
  Future<BigInt> getLightningBalance() async => lightningMsat;

  @override
  Future<String> ownNodeId() async => _nodeId;
}

/// Pompa manual: layar menyegarkan angka tiap 5 detik, jadi
/// pumpAndSettle tidak pernah selesai.
Future<void> _pumpScreen(
  WidgetTester tester, {
  required _FakeLspService service,
  List<String>? mnemonicWords = const ['abandon'],
  bool legacyWallet = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SecurityStatusScreen(
        lspService: service,
        mnemonicWords: mnemonicWords,
        legacyWallet: legacyWallet,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

/// Lepas layar supaya timer poll 5 detik berhenti.
Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

void main() {
  testWidgets('dua angka hidup: terlindungi frasa vs hanya di HP ini', (
    tester,
  ) async {
    await _pumpScreen(tester, service: _FakeLspService());

    expect(find.text('Keamanan Dana'), findsWidgets);
    expect(find.text('Terlindungi frasa'), findsOneWidget);
    // 250.000.000 nusan on-chain; satuan bawaan nusan.
    expect(find.text('250.000.000 nusan'), findsOneWidget);
    expect(find.text('Hanya di HP ini'), findsOneWidget);
    // 1.750 NUX saldo channel.
    expect(find.text('175.000.000.000 nusan'), findsOneWidget);
    expect(find.text('Lihat Frasa Backup'), findsOneWidget);
    expect(find.text('Pindah HP dengan Aman'), findsOneWidget);
    expect(
      find.text('Tutup channel dulu, baru hapus atau ganti HP'),
      findsOneWidget,
    );
    // Fitur pemulihan sudah dibangun: tombolnya wajib ada.
    expect(find.text('Pulihkan Saldo Channel'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('legacy: tidak ada perlindungan frasa, saran jujur', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      service: _FakeLspService(),
      mnemonicWords: null,
      legacyWallet: true,
    );

    expect(find.textContaining('tidak punya frasa backup'), findsOneWidget);
    // Total hanya-di-HP = on-chain + channel.
    expect(find.text('175.250.000.000 nusan'), findsOneWidget);
    expect(find.textContaining('On-chain: 250.000.000 nusan'), findsOneWidget);
    expect(
      find.textContaining('Channel: 175.000.000.000 nusan'),
      findsOneWidget,
    );
    expect(find.textContaining('buat dompet baru berfrasa'), findsOneWidget);
    expect(find.text('Lihat Frasa Backup'), findsNothing);
    expect(find.text('Pindah HP dengan Aman'), findsOneWidget);
    await _dispose(tester);
  });

  testWidgets('node belum jalan: keadaan jujur, bukan nol palsu', (
    tester,
  ) async {
    await _pumpScreen(tester, service: _FakeLspService(running: false));

    expect(find.textContaining('Node belum jalan'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('0 nusan'), findsNothing);
    expect(find.text('Terlindungi frasa'), findsNothing);
    await _dispose(tester);
  });

  testWidgets('dana jeda pengaman tampil sebagai baris ketiga', (tester) async {
    await _pumpScreen(
      tester,
      service: _FakeLspService(
        overview: (
          totalSats: BigInt.from(250000000),
          spendableSats: BigInt.from(250000000),
          timelockSats: BigInt.from(5000000),
          closingSats: BigInt.zero,
          timelockHeight: 74000,
        ),
      ),
    );

    expect(find.text('Menunggu jeda pengaman'), findsOneWidget);
    expect(find.text('5.000.000 nusan'), findsOneWidget);
    expect(find.textContaining('sekitar blok 74000'), findsOneWidget);
    expect(
      find.textContaining('Jangan hapus aplikasi sebelum dana ini masuk'),
      findsOneWidget,
    );
    await _dispose(tester);
  });
}
