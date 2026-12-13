import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/onchain_send_screen.dart';
import 'package:nux_wallet/services/fee_estimate.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/theme.dart';

class _FakeLspService extends LspService {
  String? sentAddress;
  BigInt? sentAmount;
  BigInt? sentFeeRate;
  bool sentAll = false;

  @override
  Future<String> sendOnchain({
    required String address,
    required BigInt amountSats,
    required BigInt feeRateSatPerKwu,
  }) async {
    sentAddress = address;
    sentAmount = amountSats;
    sentFeeRate = feeRateSatPerKwu;
    return 'a' * 64;
  }

  @override
  Future<String> sendAllOnchain({
    required String address,
    required BigInt feeRateSatPerKwu,
  }) async {
    sentAddress = address;
    sentFeeRate = feeRateSatPerKwu;
    sentAll = true;
    return 'b' * 64;
  }
}

class _FakeFeeEstimates extends FeeEstimateService {
  _FakeFeeEstimates(this.rate);
  final double? rate;

  @override
  Future<double?> fetchFeeRateSatPerVb() async => rate;
}

Future<void> _pump(
  WidgetTester tester,
  _FakeLspService service, {
  double? rate = 2.0,
  BigInt? spendable,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: OnchainSendScreen(
        lspService: service,
        spendableSats: spendable ?? BigInt.from(100000),
        feeEstimateService: _FakeFeeEstimates(rate),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

// Kulit main = testnet: alamat tn1 sah, nu1 salah jaringan.
const _tn = 'tn1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysn94gs7l';
const _nu = 'nu1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysnfpqwnj';

void main() {
  testWidgets('alamat jaringan lain ditolak sebelum konfirmasi',
      (tester) async {
    final service = _FakeLspService();
    await _pump(tester, service);
    await tester.enterText(find.byType(TextField).first, _nu);
    await tester.enterText(find.byType(TextField).last, '10000');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('alamat mainnet'), findsOneWidget);
    expect(service.sentAddress, isNull);
  });

  testWidgets('kirim nominal persis: konfirmasi lalu terkirim',
      (tester) async {
    final service = _FakeLspService();
    await _pump(tester, service);
    // Biaya perkiraan tampil: 2 nusan/vB x 250 vB = 500.
    expect(find.textContaining('Biaya jaringan (perkiraan)'),
        findsOneWidget);
    await tester.enterText(find.byType(TextField).first, _tn);
    await tester.enterText(find.byType(TextField).last, '10000');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    // Dialog konfirmasi: alamat penuh tampil.
    expect(find.text('Kirim on-chain?'), findsOneWidget);
    expect(find.text(_tn), findsWidgets);
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    expect(service.sentAddress, _tn);
    expect(service.sentAmount, BigInt.from(10000));
    // Tarif eksplisit 2 nusan/vB = 500 nusan/kwu.
    expect(service.sentFeeRate, BigInt.from(500));
    // Status jujur: menunggu konfirmasi terjadwal.
    expect(find.text('Terkirim ke jaringan'), findsOneWidget);
    expect(find.textContaining('menunggu konfirmasi'), findsOneWidget);
  });

  testWidgets('nominal + biaya melebihi saldo ditolak', (tester) async {
    final service = _FakeLspService();
    await _pump(tester, service);
    await tester.enterText(find.byType(TextField).first, _tn);
    // 99.600 + biaya 500 > 100.000.
    await tester.enterText(find.byType(TextField).last, '99600');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('melebihi saldo'), findsOneWidget);
    expect(service.sentAddress, isNull);
  });

  testWidgets('kirim semua memakai sendAll dan menampilkan perkiraan '
      'diterima', (tester) async {
    final service = _FakeLspService();
    await _pump(tester, service);
    await tester.enterText(find.byType(TextField).first, _tn);
    await tester.tap(find.text('Kirim semua'));
    await tester.pumpAndSettle();
    // 100.000 - 500 = 99.500 diterima (perkiraan).
    expect(find.textContaining('99.500'), findsWidgets);
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    expect(service.sentAll, isTrue);
    expect(service.sentAddress, _tn);
  });

  testWidgets('estimasi gagal: tarif minimum ditampilkan terbuka, '
      'kirim tetap jalan', (tester) async {
    final service = _FakeLspService();
    await _pump(tester, service, rate: null);
    expect(find.textContaining('tarif minimum jaringan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, _tn);
    await tester.enterText(find.byType(TextField).last, '10000');
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    // Tarif minimum 1 nusan/vB = 250 nusan/kwu.
    expect(service.sentFeeRate, BigInt.from(250));
  });
}
