import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/receive_screen.dart';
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

  int? lastJitExpirySecs;
  int? lastRegularExpirySecs;

  _FakeLspService({this.offlineMode = false});

  @override
  bool get isRunning => true;

  @override
  bool get isOfflineMode => offlineMode;

  @override
  Future<List<PaymentDetails>> listPayments() async => [];

  @override
  Future<BigInt> usableInboundCapacityMsat() async => BigInt.zero;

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

    testWidgets('chip 26 jam: invoice dibuat dengan masa berlaku 26 jam', (
      tester,
    ) async {
      final fake = _FakeLspService();
      await tester.pumpWidget(_app(ReceiveScreen(lspService: fake)));
      await _pumpManual(tester);
      expect(find.text('Masa berlaku'), findsOneWidget);
      expect(find.text('26 jam'), findsOneWidget);
      await tester.tap(find.text('26 jam'));
      await tester.pump();
      await _buatInvoice(tester);
      expect(tester.takeException(), isNull);
      expect(fake.lastJitExpirySecs, 26 * 3600);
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
}
