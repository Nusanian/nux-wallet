import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/lib.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/transaction_detail_screen.dart';
import 'package:nux_wallet/theme.dart';

final _hashHex = 'ab' * 32;

PaymentDetails _bolt11Payment({
  required List<int> idBytes,
  PaymentDirection direction = PaymentDirection.inbound,
}) {
  return PaymentDetails(
    id: PaymentId(data: Uint8List.fromList(idBytes)),
    kind: PaymentKind_Bolt11(
      hash: PaymentHash(
        data: U8Array32(Uint8List.fromList(List.filled(32, 0xAB))),
      ),
    ),
    amountMsat: BigInt.from(5000000),
    direction: direction,
    status: PaymentStatus.succeeded,
    latestUpdateTimestamp: BigInt.from(1762000000),
  );
}

Future<void> _pumpDetail(
  WidgetTester tester, {
  required PaymentDetails payment,
  String? routeTag,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: TransactionDetailScreen(payment: payment, routeTag: routeTag),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('showPaymentIdRow', () {
    test('ID sama dengan hash: sembunyikan', () {
      expect(
        showPaymentIdRow(paymentIdHex: _hashHex, paymentHashHex: _hashHex),
        isFalse,
      );
    });

    test('beda huruf besar/kecil saja: tetap sembunyikan', () {
      expect(
        showPaymentIdRow(
          paymentIdHex: _hashHex.toUpperCase(),
          paymentHashHex: _hashHex,
        ),
        isFalse,
      );
    });

    test('ID benar-benar berbeda: tampilkan', () {
      expect(
        showPaymentIdRow(paymentIdHex: 'cd' * 32, paymentHashHex: _hashHex),
        isTrue,
      );
    });

    test('tanpa hash (on-chain): tampilkan', () {
      expect(
        showPaymentIdRow(paymentIdHex: _hashHex, paymentHashHex: null),
        isTrue,
      );
    });
  });

  testWidgets('Bolt11 ID = hash: baris ID hilang, hash tetap tampil', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      payment: _bolt11Payment(idBytes: List.filled(32, 0xAB)),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('ID Pembayaran'), findsNothing);
    expect(find.text('Hash Pembayaran'), findsOneWidget);
    expect(find.text(_hashHex), findsOneWidget);
  });

  testWidgets('Bolt11 ID berbeda dari hash: kedua baris tampil', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      payment: _bolt11Payment(idBytes: List.filled(32, 0xCD)),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('ID Pembayaran'), findsOneWidget);
    expect(find.text('Hash Pembayaran'), findsOneWidget);
    expect(find.text('cd' * 32), findsOneWidget);
    expect(find.text(_hashHex), findsOneWidget);
  });

  testWidgets('tag held: penanda + kalimat sempat ditahan tampil', (
    tester,
  ) async {
    await _pumpDetail(
      tester,
      payment: _bolt11Payment(idBytes: List.filled(32, 0xAB)),
      routeTag: 'held',
    );
    expect(tester.takeException(), isNull);
    expect(find.text('⚡ ⏸'), findsOneWidget);
    expect(
      find.text(
        'Sempat ditahan LSP saat aplikasi tertutup, lalu diteruskan saat aplikasi dibuka lagi.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tanpa tag: terima tahan online tampil normal', (tester) async {
    await _pumpDetail(
      tester,
      payment: _bolt11Payment(idBytes: List.filled(32, 0xAB)),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('⚡ Lightning'), findsOneWidget);
    expect(find.textContaining('Sempat ditahan'), findsNothing);
  });
}
