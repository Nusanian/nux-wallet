import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/receive_screen.dart';
import 'package:nux_wallet/services/hold_scid_service.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/services/offline_bridge.dart';
import 'package:nux_wallet/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Layanan palsu minimal: node berjalan, tanpa pembayaran, tanpa
/// kapasitas terima (gerbang kode statis tertutup — tombolnya
/// tetap tampil dalam konteks online, hanya dinonaktifkan).
/// Mencatat expirySecs yang diteruskan ke pembuatan invoice.
class _FakeLspService extends LspService {
  final bool offlineMode;
  final BigInt inboundMsat;

  int? lastJitExpirySecs;
  int? lastRegularExpirySecs;
  int? lastHoldExpirySecs;
  BigInt? lastHoldScid;
  bool holdCreationFails = false;

  _FakeLspService({this.offlineMode = false, BigInt? inboundMsat})
    : inboundMsat = inboundMsat ?? BigInt.zero;

  @override
  bool get isRunning => true;

  @override
  bool get isOfflineMode => offlineMode;

  @override
  Future<List<PaymentDetails>> listPayments() async => [];

  @override
  Future<BigInt> usableInboundCapacityMsat() async => inboundMsat;
  @override
  Future<BigInt> largestUsableInboundCapacityMsat() async => inboundMsat;

  @override
  Future<String> ownNodeId() async => '02${'11' * 32}';

  @override
  Future<Event?> pollNextEvent() async => null;

  @override
  Future<String> createJitInvoice({
    required BigInt amountMsat,
    required String description,
    int expirySecs = 3600,
  }) async {
    lastJitExpirySecs = expirySecs;
    return 'lnnu1uji';
  }

  @override
  Future<String> createRegularInvoice({
    required BigInt amountMsat,
    required String description,
    int expirySecs = 3600,
  }) async {
    lastRegularExpirySecs = expirySecs;
    return 'lnnu1uji';
  }

  @override
  Future<String> createHoldInvoice({
    required BigInt amountMsat,
    required String description,
    required int expirySecs,
    required BigInt holdScid,
    required String lspNodeId,
    required int cltvDelta,
    required int feeBaseMsat,
    required int feePropMillionths,
  }) async {
    if (holdCreationFails) throw StateError('scid basi');
    lastHoldExpirySecs = expirySecs;
    lastHoldScid = holdScid;
    return 'lnnu1uji';
  }
}

/// Layanan hold-SCID palsu berbasis MockClient: [statusCode] 200
/// memberi parameter sah, selain itu badan error server.
HoldScidService _fakeHoldService({
  int statusCode = 200,
  bool isOfficialLsp = true,
  void Function()? onCall,
}) {
  const lspNodeId =
      '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  return HoldScidService(
    client: MockClient((_) async {
      onCall?.call();
      if (statusCode == 200) {
        return http.Response(
          '{"ok":true,"hold_scid":81234567890123456,"cltv_delta":144,'
          '"lsp_node_id":"$lspNodeId","fee_base_msat":1000,'
          '"fee_prop_millionths":0}',
          200,
        );
      }
      return http.Response('{"ok":false,"error":"no_hold_scid"}', statusCode);
    }),
    nodeSecretKey: Uint8List.fromList(List.generate(32, (i) => i + 1)),
    isOfficialLsp: isOfficialLsp,
    baseUrlOverride: 'https://contoh.test/sewa',
    nowSeconds: () => 1796308000,
  );
}

Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

/// Pompa manual: pengawas event layar memakai timer periodik 2
/// detik, jadi pumpAndSettle tidak pernah selesai.
Future<void> _pumpManual(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ReceiveScreen catatan Kode Bayar Statis offline (G5.2)', () {
    testWidgets('boot offline: catatan tampil, tombol kode tidak ada', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(ReceiveScreen(lspService: _FakeLspService(offlineMode: true))),
      );
      await _pumpManual(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          'Kode Bayar Statis tidak bisa dipakai tanpa internet — terima lewat invoice di atas.',
        ),
        findsOneWidget,
      );
      expect(find.text('Kode Bayar Statis'), findsNothing);
    });

    testWidgets('jembatan tertaut: catatan tampil', (tester) async {
      final bridge = OfflineBridgeService()
        ..sessionActive = true
        ..phase = OfflineBridgePhase.linked
        ..linkedEndpointId = 'uji-endpoint';
      await tester.pumpWidget(
        _app(ReceiveScreen(lspService: _FakeLspService(), bridge: bridge)),
      );
      await _pumpManual(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.text(
          'Kode Bayar Statis tidak bisa dipakai tanpa internet — terima lewat invoice di atas.',
        ),
        findsOneWidget,
      );
      expect(find.text('Kode Bayar Statis'), findsNothing);
    });

    testWidgets(
      'sesi jembatan aktif tapi belum tertaut (kasus 3 Des 2026): catatan tidak tampil, tombol kode tampil',
      (tester) async {
        // Niat sesi saja (ON tanpa peer) bukan konteks offline:
        // lantai JIT tetap jalan, Kode Bayar Statis tetap ada.
        final bridge = OfflineBridgeService()..sessionActive = true;
        await tester.pumpWidget(
          _app(ReceiveScreen(lspService: _FakeLspService(), bridge: bridge)),
        );
        await _pumpManual(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Kode Bayar Statis'), findsOneWidget);
        expect(
          find.text(
            'Kode Bayar Statis tidak bisa dipakai tanpa internet — terima lewat invoice di atas.',
          ),
          findsNothing,
        );
      },
    );

    testWidgets('online: tombol kode tampil, catatan tidak ada', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(ReceiveScreen(lspService: _FakeLspService())),
      );
      await _pumpManual(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Kode Bayar Statis'), findsOneWidget);
      expect(
        find.text(
          'Kode Bayar Statis tidak bisa dipakai tanpa internet — terima lewat invoice di atas.',
        ),
        findsNothing,
      );
    });
  });

  group('ReceiveScreen pilihan masa berlaku invoice (7 Des 2026)', () {
    Future<void> _buatInvoice(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, '250');
      await tester.tap(find.text('Buat Invoice'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('bawaan: invoice dibuat dengan masa berlaku 1 jam', (
      tester,
    ) async {
      final fake = _FakeLspService();
      await tester.pumpWidget(_app(ReceiveScreen(lspService: fake)));
      await _pumpManual(tester);
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(fake.lastJitExpirySecs, 3600);
    });

    testWidgets('chip 30 jam: invoice dibuat dengan masa berlaku 30 jam', (
      tester,
    ) async {
      final fake = _FakeLspService();
      await tester.pumpWidget(_app(ReceiveScreen(lspService: fake)));
      await _pumpManual(tester);
      expect(find.text('Masa berlaku'), findsOneWidget);
      expect(find.text('30 jam'), findsOneWidget);
      await tester.tap(find.text('30 jam'));
      await tester.pump();
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(fake.lastJitExpirySecs, 30 * 3600);
    });

    testWidgets('chip 2 hari: invoice dibuat dengan masa berlaku 2 hari', (
      tester,
    ) async {
      final fake = _FakeLspService();
      await tester.pumpWidget(_app(ReceiveScreen(lspService: fake)));
      await _pumpManual(tester);
      await tester.tap(find.text('2 hari'));
      await tester.pump();
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(fake.lastJitExpirySecs, 2 * 24 * 3600);
    });
  });

  group('ReceiveScreen invoice tahan hold-SCID (13 Des 2026)', () {
    Future<void> _buatInvoice(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, '250');
      await tester.tap(find.text('Buat Invoice'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Ruang terima 100.000 nusan: nominal 250 muat longgar.
    _FakeLspService fakeCukup() =>
        _FakeLspService(inboundMsat: BigInt.from(100000000));

    testWidgets(
      'ruang cukup + SCID ada: invoice tahan expiry 24 jam + catatan tampil',
      (tester) async {
        final fake = fakeCukup();
        await tester.pumpWidget(
          _app(
            ReceiveScreen(
              lspService: fake,
              holdScidService: _fakeHoldService(),
            ),
          ),
        );
        await _pumpManual(tester);
        await _buatInvoice(tester);
        expect(tester.takeException(), isNull);
        expect(fake.lastHoldExpirySecs, 86400);
        expect(fake.lastHoldScid, BigInt.from(81234567890123456));
        expect(fake.lastRegularExpirySecs, isNull);
        expect(fake.lastJitExpirySecs, isNull);
        expect(
          find.textContaining('Invoice ini berlaku 24 jam.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'chip 30 jam + jalur tahan: expiry tetap 30 jam dan tampil jujur',
      (tester) async {
        final fake = fakeCukup();
        await tester.pumpWidget(
          _app(
            ReceiveScreen(
              lspService: fake,
              holdScidService: _fakeHoldService(),
            ),
          ),
        );
        await _pumpManual(tester);
        await tester.tap(find.text('30 jam'));
        await tester.pump();
        await _buatInvoice(tester);
        expect(tester.takeException(), isNull);
        expect(fake.lastHoldExpirySecs, 30 * 3600);
        expect(
          find.textContaining('Invoice ini berlaku 30 jam.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SCID 404: jatuh ke invoice biasa + catatan jujur, terima tidak gagal',
      (tester) async {
        final fake = fakeCukup();
        await tester.pumpWidget(
          _app(
            ReceiveScreen(
              lspService: fake,
              holdScidService: _fakeHoldService(statusCode: 404),
            ),
          ),
        );
        await _pumpManual(tester);
        await _buatInvoice(tester);
        expect(tester.takeException(), isNull);
        expect(fake.lastHoldExpirySecs, isNull);
        expect(fake.lastRegularExpirySecs, 3600);
        expect(find.textContaining('Invoice biasa dibuat'), findsOneWidget);
        expect(find.textContaining('Invoice ini berlaku'), findsNothing);
      },
    );

    testWidgets(
      'custom LSP: invoice biasa + catatan jujur tanpa bertanya jaringan',
      (tester) async {
        var calls = 0;
        final fake = fakeCukup();
        await tester.pumpWidget(
          _app(
            ReceiveScreen(
              lspService: fake,
              holdScidService: _fakeHoldService(
                isOfficialLsp: false,
                onCall: () => calls++,
              ),
            ),
          ),
        );
        await _pumpManual(tester);
        await _buatInvoice(tester);
        expect(tester.takeException(), isNull);
        expect(calls, 0);
        expect(fake.lastRegularExpirySecs, 3600);
        expect(find.textContaining('Invoice biasa dibuat'), findsOneWidget);
      },
    );

    testWidgets('buat invoice tahan gagal: jatuh ke invoice biasa', (
      tester,
    ) async {
      final fake = fakeCukup()..holdCreationFails = true;
      await tester.pumpWidget(
        _app(
          ReceiveScreen(lspService: fake, holdScidService: _fakeHoldService()),
        ),
      );
      await _pumpManual(tester);
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(fake.lastRegularExpirySecs, 3600);
      expect(find.textContaining('Invoice biasa dibuat'), findsOneWidget);
    });

    testWidgets('ruang kurang: tetap JIT, hold-SCID tidak diambil', (
      tester,
    ) async {
      var calls = 0;
      final fake = _FakeLspService(); // ruang nol
      await tester.pumpWidget(
        _app(
          ReceiveScreen(
            lspService: fake,
            holdScidService: _fakeHoldService(onCall: () => calls++),
          ),
        ),
      );
      await _pumpManual(tester);
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(calls, 0);
      expect(fake.lastJitExpirySecs, 3600);
      expect(fake.lastHoldExpirySecs, isNull);
    });

    testWidgets('konteks offline: invoice biasa, hold-SCID tidak diambil', (
      tester,
    ) async {
      var calls = 0;
      final fake = _FakeLspService(
        offlineMode: true,
        inboundMsat: BigInt.from(100000000),
      );
      await tester.pumpWidget(
        _app(
          ReceiveScreen(
            lspService: fake,
            holdScidService: _fakeHoldService(onCall: () => calls++),
          ),
        ),
      );
      await _pumpManual(tester);
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(calls, 0);
      expect(fake.lastRegularExpirySecs, 3600);
      expect(fake.lastHoldExpirySecs, isNull);
      expect(find.textContaining('Invoice biasa dibuat'), findsNothing);
    });
  });
}
