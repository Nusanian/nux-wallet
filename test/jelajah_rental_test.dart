import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/jelajah_screen.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/services/rental_orders.dart';
import 'package:nux_wallet/services/sewa_service.dart';
import 'package:nux_wallet/theme.dart';

/// Etalase Sewa Channel di Jelajah (30 Nov 2026): paket dari server,
/// kartu Sewaku, dan kartu gagal-muat. Layanan disuntik (MockClient);
/// LspService asli dipakai tapi tidak pernah dipanggil di tes ini
/// (ownNodeId/payInvoice hanya di alur Sewa, tidak di muat awal).

Widget _app(Widget home) {
  // JelajahScreen bukan Scaffold (di aplikasi ia tab di dalam
  // Scaffold Beranda) — bungkus Scaffold di sini supaya TextField
  // punya leluhur Material.
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: home),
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

MockClient _clientOk() {
  return MockClient((request) async {
    if (request.url.path == '/sewa/paket') {
      return http.Response.bytes(
        utf8.encode(
          '{"packages":['
          '{"id":"kecil-7","label":"Kecil — 7 hari",'
          '"capacity_nusan":25000,"duration_secs":604800,"fee_nusan":2500},'
          '{"id":"jumbo-30","label":"Jumbo — 30 hari",'
          '"capacity_nusan":1000000000,"duration_secs":2592000,'
          '"fee_nusan":100000000}]}',
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('{}', 404);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Etalase Sewa Channel', () {
    testWidgets('paket dari server tampil sebagai kartu',
        (tester) async {
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: SewaService(client: _clientOk()),
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Kecil — 7 hari'));
      expect(find.text('Jumbo — 30 hari'), findsOneWidget);
      expect(find.text('Sewa Channel'), findsOneWidget);
      // Fee tampil di kartu (2.500 nusan, unit bawaan nusan).
      expect(find.textContaining('2.500'), findsWidgets);
    });

    testWidgets('tiap kartu paket memakai ikon tiernya', (tester) async {
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: SewaService(client: _clientOk()),
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Kecil — 7 hari'));
      expect(find.byIcon(Icons.spa_rounded), findsOneWidget);
      expect(find.byIcon(Icons.flight_rounded), findsOneWidget);
      expect(find.byIcon(Icons.local_offer_rounded), findsNothing);
    });

    testWidgets('server gagal -> kartu coba-lagi, bukan crash',
        (tester) async {
      final gagal = SewaService(
        client: MockClient((_) async => http.Response('error', 500)),
      );
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: gagal,
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.text('Tidak bisa memuat paket — periksa internet lalu coba lagi.'),
      );
      expect(find.text('Coba Lagi'), findsOneWidget);
    });

    testWidgets('sewa aktif tampil di Sewaku dengan hitung mundur',
        (tester) async {
      final store = RentalOrderStore();
      final expires = DateTime.now()
              .add(const Duration(days: 6, hours: 4))
              .millisecondsSinceEpoch ~/
          1000;
      await store.upsert(
        RentalRecord(
          orderId: 'sewa-abc123',
          packageId: 'kecil-7',
          packageLabel: 'Kecil — 7 hari',
          capacityNusan: 25000,
          feeNusan: 2500,
          durationSecs: 604800,
          userChannelId:
              '324866683965752351048921409200041487816',
          channelReadyAt: expires - 604800,
          expiresAt: expires,
          status: 'active',
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          invoice: 'lntn2500...',
        ),
      );
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: SewaService(client: _clientOk()),
            rentalStore: store,
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.text('Sewa Kecil — 7 hari'),
      );
      expect(find.textContaining('Sisa 6 hari'), findsOneWidget);
    });

    testWidgets('ketuk kartu Sewaku -> layar order (channel aktif)',
        (tester) async {
      final store = RentalOrderStore();
      final expires = DateTime.now()
              .add(const Duration(days: 6, hours: 4))
              .millisecondsSinceEpoch ~/
          1000;
      await store.upsert(
        RentalRecord(
          orderId: 'sewa-abc123',
          packageId: 'kecil-7',
          packageLabel: 'Kecil — 7 hari',
          capacityNusan: 25000,
          feeNusan: 2500,
          durationSecs: 604800,
          userChannelId:
              '324866683965752351048921409200041487816',
          channelReadyAt: expires - 604800,
          expiresAt: expires,
          status: 'active',
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          invoice: 'lntn2500...',
        ),
      );
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: SewaService(client: _clientOk()),
            rentalStore: store,
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.text('Sewa Kecil — 7 hari'),
      );
      await tester.tap(find.text('Sewa Kecil — 7 hari'));
      await _pumpUntilFound(tester, find.text('Channel sewa aktif'));
      expect(find.textContaining('Bisa terima sampai sekitar'), findsOneWidget);
    });

    testWidgets('lacak order lama lewat ID -> kartu Sewaku muncul',
        (tester) async {
      final expires = DateTime.now()
              .add(const Duration(days: 29, hours: 4))
              .millisecondsSinceEpoch ~/
          1000;
      final lacak = MockClient((request) async {
        if (request.url.path == '/sewa/paket') {
          return http.Response.bytes(
            utf8.encode(
              '{"packages":['
              '{"id":"jumbo-30","label":"Jumbo — 30 hari",'
              '"capacity_nusan":1000000000,"duration_secs":2592000,'
              '"fee_nusan":100000000}]}',
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/sewa/sewa/sewa-lama123') {
          return http.Response.bytes(
            utf8.encode(
              '{"order_id":"sewa-lama123","package_id":"jumbo-30",'
              '"buyer_node_id":"039b72","capacity_nusan":1000000000,'
              '"duration_secs":2592000,"fee_nusan":100000000,'
              '"invoice":"lntn100m...","payment_hash":"2a05",'
              '"status":"active","user_channel_id":"287615",'
              '"channel_ready_at":$expires,"expires_at":$expires,'
              '"close_height":null,"created_at":$expires}',
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: LspService(),
            sewaService: SewaService(client: lacak),
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Jumbo — 30 hari'));
      final field = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == 'ID order, mis. sewa-…',
      );
      expect(field, findsOneWidget);
      await tester.enterText(field, 'sewa-lama123');
      await tester.tap(find.text('Lacak'));
      await _pumpUntilFound(
        tester,
        find.text('Sewa Jumbo — 30 hari'),
      );
      expect(
        find.text('Order ditemukan — ditambahkan ke daftar sewa.'),
        findsOneWidget,
      );
    });

    testWidgets('daftar server -> order lama tampil tanpa ID',
        (tester) async {
      final expires = DateTime.now()
              .add(const Duration(days: 29, hours: 4))
              .millisecondsSinceEpoch ~/
          1000;
      final daftar = MockClient((request) async {
        if (request.url.path == '/sewa/paket') {
          return http.Response.bytes(
            utf8.encode(
              '{"packages":['
              '{"id":"jumbo-30","label":"Jumbo — 30 hari",'
              '"capacity_nusan":1000000000,"duration_secs":2592000,'
              '"fee_nusan":100000000}]}',
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/sewa/daftar' &&
            request.url.queryParameters['buyer'] == '039b72') {
          return http.Response.bytes(
            utf8.encode(
              '{"orders":['
              '{"order_id":"sewa-lama123","package_id":"jumbo-30",'
              '"buyer_node_id":"039b72","capacity_nusan":1000000000,'
              '"duration_secs":2592000,"fee_nusan":100000000,'
              '"invoice":"lntn100m...","payment_hash":"2a05",'
              '"status":"active","user_channel_id":"287615",'
              '"channel_ready_at":$expires,"expires_at":$expires,'
              '"close_height":null,"created_at":$expires}]}',
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      });
      await tester.pumpWidget(
        _app(
          JelajahScreen(
            lspService: _LspPalsu(),
            sewaService: SewaService(client: daftar),
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.text('Sewa Jumbo — 30 hari'),
      );
      expect(find.textContaining('Sisa 29 hari'), findsOneWidget);
    });
  });

  group('rentalTierIcon', () {
    test('sembilan tier memetakan ke ikonnya masing-masing', () {
      expect(rentalTierIcon('kecil-7'), Icons.spa_rounded);
      expect(rentalTierIcon('sedang-7'), Icons.eco_rounded);
      expect(rentalTierIcon('besar-30'), Icons.park_rounded);
      expect(rentalTierIcon('raksasa-30'), Icons.terrain_rounded);
      expect(rentalTierIcon('paus-30'), Icons.waves_rounded);
      expect(rentalTierIcon('jumbo-30'), Icons.flight_rounded);
      expect(rentalTierIcon('kolosal-30'), Icons.account_balance_rounded);
      expect(rentalTierIcon('titan-30'), Icons.bolt_rounded);
      expect(rentalTierIcon('legenda-30'), Icons.emoji_events_rounded);
    });

    test('tier tak dikenal -> ikon tagihan umum', () {
      expect(rentalTierIcon('baru-30'), Icons.local_offer_rounded);
      expect(rentalTierIcon(''), Icons.local_offer_rounded);
    });
  });
}

/// Node palsu untuk tes: ownNodeId langsung mengembalikan ID
/// tanpa FFI (node asli tidak jalan di tes widget).
class _LspPalsu extends LspService {
  @override
  Future<String> ownNodeId() async => '039b72';
}
