import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/services/sewa_service.dart';

const _packagesJson =
    '{"packages":['
    '{"id":"kecil-7","label":"Kecil — 7 hari","capacity_nusan":25000,'
    '"duration_secs":604800,"fee_nusan":2500},'
    '{"id":"jumbo-30","label":"Jumbo — 30 hari","capacity_nusan":1000000000,'
    '"duration_secs":2592000,"fee_nusan":100000000},'
    '{"id":"rusak","label":"tanpa angka"}'
    ']}';

const _orderJson =
    '{"order_id":"sewa-abc123","package_id":"kecil-7",'
    '"buyer_node_id":"02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",'
    '"capacity_nusan":25000,"duration_secs":604800,"fee_nusan":2500,'
    '"invoice":"lntn2500...","payment_hash":"ab12","status":"active",'
    '"user_channel_id":"324866683965752351048921409200041487816",'
    '"channel_ready_at":1796308207,"expires_at":1796913007,'
    '"created_at":1796308000}';

const _kecil = SewaPackage(
  id: 'kecil-7',
  label: 'Kecil — 7 hari',
  capacityNusan: 25000,
  durationSecs: 604800,
  feeNusan: 2500,
);

void main() {
  group('SewaService.fetchPackages', () {
    test('daftar paket terurai; entri rusak dilewati', () async {
      // Response.bytes + utf8: label paket mengandung '—' yang
      // bukan latin-1 — persis seperti JSON UTF-8 server asli.
      final client = MockClient(
        (request) async => http.Response.bytes(
          utf8.encode(_packagesJson),
          200,
          headers: {'content-type': 'application/json'},
        ),
      );
      final service = SewaService(client: client);
      final packages = await service.fetchPackages();
      expect(packages, isNotNull);
      expect(packages!.length, 2);
      expect(packages[0].id, 'kecil-7');
      expect(packages[0].durationDays, 7);
      expect(packages[1].id, 'jumbo-30');
      expect(packages[1].durationDays, 30);
      expect(packages[1].capacityNusan, 1000000000);
    });

    test('server 500 / JSON rusak / jaringan gagal -> null', () async {
      final fail500 = SewaService(
        client: MockClient((_) async => http.Response('error', 500)),
      );
      expect(await fail500.fetchPackages(), isNull);
      final badJson = SewaService(
        client: MockClient((_) async => http.Response('bukan json', 200)),
      );
      expect(await badJson.fetchPackages(), isNull);
      final noNet = SewaService(
        client: MockClient((_) async => throw Exception('offline')),
      );
      expect(await noNet.fetchPackages(), isNull);
    });
  });

  group('SewaService.createOrder', () {
    test('201 -> order menunggu bayar, kapasitas/durasi dari paket',
        () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/sewa/sewa');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['package_id'], 'kecil-7');
        expect(body['buyer_node_id'], '02bb');
        return http.Response(
          '{"order_id":"sewa-xyz","package_id":"kecil-7",'
          '"invoice":"lntn2500...","payment_hash":"cd34",'
          '"amount_nusan":2500}',
          201,
        );
      });
      final service = SewaService(client: client);
      final order = await service.createOrder(
        package: _kecil,
        buyerNodeId: '02bb',
      );
      expect(order.orderId, 'sewa-xyz');
      expect(order.status, 'awaiting_payment');
      expect(order.capacityNusan, 25000);
      expect(order.durationSecs, 604800);
      expect(order.feeNusan, 2500);
      expect(order.userChannelId, '');
    });

    test('409 treasury tidak cukup -> kode insufficient_treasury',
        () async {
      final client = MockClient(
        (_) async => http.Response(
          '{"ok":false,"error":"insufficient_treasury",'
          '"message":"modal treasury tidak cukup"}',
          409,
        ),
      );
      final service = SewaService(client: client);
      expect(
        () => service.createOrder(package: _kecil, buyerNodeId: '02bb'),
        throwsA(
          isA<SewaException>().having(
            (e) => e.code,
            'code',
            'insufficient_treasury',
          ),
        ),
      );
    });

    test('409 terlalu banyak order -> kode too_many_orders', () async {
      final client = MockClient(
        (_) async => http.Response(
          '{"ok":false,"error":"too_many_orders"}',
          409,
        ),
      );
      final service = SewaService(client: client);
      expect(
        () => service.createOrder(package: _kecil, buyerNodeId: '02bb'),
        throwsA(
          isA<SewaException>().having(
            (e) => e.code,
            'code',
            'too_many_orders',
          ),
        ),
      );
    });

    test('jaringan gagal -> kode jaringan', () async {
      final client = MockClient((_) async => throw Exception('offline'));
      final service = SewaService(client: client);
      expect(
        () => service.createOrder(package: _kecil, buyerNodeId: '02bb'),
        throwsA(
          isA<SewaException>().having((e) => e.code, 'code', 'jaringan'),
        ),
      );
    });
  });

  group('SewaService.fetchOrder', () {
    test('200 -> order terurai lengkap', () async {
      final client = MockClient(
        (request) async {
          // Jalur publik segmen ganda (nginx memotong satu /sewa/).
          expect(request.url.path, '/sewa/sewa/sewa-abc123');
          return http.Response(_orderJson, 200);
        },
      );
      final service = SewaService(client: client);
      final order = await service.fetchOrder('sewa-abc123');
      expect(order, isNotNull);
      expect(order!.status, 'active');
      expect(order.userChannelId,
          '324866683965752351048921409200041487816');
      expect(order.expiresAt, 1796913007);
      expect(order.channelReadyAt, 1796308207);
    });

    test('404 / jaringan gagal -> null', () async {
      final notFound = SewaService(
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      expect(await notFound.fetchOrder('sewa-tidak-ada'), isNull);
      final noNet = SewaService(
        client: MockClient((_) async => throw Exception('offline')),
      );
      expect(await noNet.fetchOrder('sewa-abc123'), isNull);
    });
  });

  group('SewaService.fetchOrders', () {
    test('200 -> daftar order terurai', () async {
      final client = MockClient(
        (request) async {
          expect(request.url.path, '/sewa/daftar');
          expect(request.url.queryParameters['buyer'], '039b72');
          return http.Response(
            '{"orders":['
            '{"order_id":"sewa-aaa111","package_id":"kecil-7",'
            '"buyer_node_id":"039b72","capacity_nusan":25000,'
            '"duration_secs":604800,"fee_nusan":2500,'
            '"invoice":"lntn2500...","payment_hash":"ab12",'
            '"status":"awaiting_payment","user_channel_id":null,'
            '"channel_ready_at":null,"expires_at":1796913007,'
            '"close_height":null,"created_at":1796308000},'
            '{"order_id":"sewa-bbb222","package_id":"jumbo-30",'
            '"buyer_node_id":"039b72","capacity_nusan":1000000000,'
            '"duration_secs":2592000,"fee_nusan":100000000,'
            '"invoice":"lntn100m...","payment_hash":"2a05",'
            '"status":"active","user_channel_id":"287615",'
            '"channel_ready_at":1795713733,"expires_at":1798305733,'
            '"close_height":null,"created_at":1795711605}'
            ']}',
            200,
          );
        },
      );
      final service = SewaService(client: client);
      final orders = await service.fetchOrders('039b72');
      expect(orders.length, 2);
      expect(
        orders.map((o) => o.orderId),
        ['sewa-aaa111', 'sewa-bbb222'],
      );
      expect(orders[1].status, 'active');
    });

    test('404 / jaringan gagal -> daftar kosong', () async {
      final notFound = SewaService(
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      expect(await notFound.fetchOrders('039b72'), isEmpty);
      final noNet = SewaService(
        client: MockClient((_) async => throw Exception('offline')),
      );
      expect(await noNet.fetchOrders('039b72'), isEmpty);
    });
  });

  group('rentalStepFromStatus', () {
    test('semua status server terpetakan', () {
      expect(rentalStepFromStatus('awaiting_payment'),
          RentalStep.awaitingPayment);
      expect(rentalStepFromStatus('paid'), RentalStep.paid);
      expect(rentalStepFromStatus('opening'), RentalStep.opening);
      expect(rentalStepFromStatus('active'), RentalStep.active);
      expect(rentalStepFromStatus('closing'), RentalStep.closing);
      expect(rentalStepFromStatus('force_closing'), RentalStep.closing);
      expect(rentalStepFromStatus('timelocked'), RentalStep.closing);
      expect(rentalStepFromStatus('closed'), RentalStep.done);
      expect(rentalStepFromStatus('cancelled'), RentalStep.failed);
      expect(rentalStepFromStatus('status-baru'),
          RentalStep.awaitingPayment);
    });
  });

  group('rentalRemainingParts', () {
    test('sisa 2 hari 3 jam 10 menit', () {
      final now = DateTime(2026, 11, 30, 12, 0, 0);
      final expires = DateTime(2026, 12, 2, 15, 10, 0)
              .millisecondsSinceEpoch ~/
          1000;
      final parts =
          rentalRemainingParts(expiresAtEpoch: expires, now: now);
      expect(parts.days, 2);
      expect(parts.hours, 3);
      expect(parts.minutes, 10);
      expect(parts.expired, isFalse);
    });

    test('sudah lewat -> expired', () {
      final now = DateTime(2026, 12, 4, 12, 0, 0);
      final expires = DateTime(2026, 12, 2, 15, 10, 0)
              .millisecondsSinceEpoch ~/
          1000;
      final parts =
          rentalRemainingParts(expiresAtEpoch: expires, now: now);
      expect(parts.expired, isTrue);
    });
  });

  group('rentalLocalizedLabel', () {
    test('tier ID mengikuti bahasa Indonesia', () {
      final l10n = lookupAppLocalizations(const Locale('id'));
      expect(
        rentalLocalizedLabel(l10n, 'kecil-7', 604800, 'Kecil — 7 hari'),
        'Kecil — 7 hari',
      );
      expect(
        rentalLocalizedLabel(l10n, 'raksasa-30', 2592000, 'Raksasa — 30 hari'),
        'Raksasa — 30 hari',
      );
      expect(
        rentalLocalizedLabel(l10n, 'legenda-30', 2592000, 'Legenda — 30 hari'),
        'Legenda — 30 hari',
      );
    });

    test('tier EN mengikuti bahasa Inggris', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        rentalLocalizedLabel(l10n, 'kecil-7', 604800, 'Kecil — 7 hari'),
        'Small — 7 days',
      );
      expect(
        rentalLocalizedLabel(l10n, 'sedang-7', 604800, 'Sedang — 7 hari'),
        'Medium — 7 days',
      );
      expect(
        rentalLocalizedLabel(l10n, 'paus-30', 2592000, 'Paus — 30 hari'),
        'Whale — 30 days',
      );
      expect(
        rentalLocalizedLabel(l10n, 'kolosal-30', 2592000, 'Kolosal — 30 hari'),
        'Colossal — 30 days',
      );
      expect(
        rentalLocalizedLabel(l10n, 'titan-30', 2592000, 'Titan — 30 hari'),
        'Titan — 30 days',
      );
      expect(
        rentalLocalizedLabel(l10n, 'jumbo-30', 2592000, 'Jumbo — 30 hari'),
        'Jumbo — 30 days',
      );
    });

    test('tier tak dikenal -> label server (cadangan)', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        rentalLocalizedLabel(l10n, 'baru-14', 1209600, 'Baru — 14 hari'),
        'Baru — 14 hari',
      );
      expect(
        rentalLocalizedLabel(l10n, 'tanpatanda', 604800, 'Label Server'),
        'Label Server',
      );
    });
  });

  group('SewaService.baseUrl', () {
    test('testnet -> /sewa; mainnet -> /sewa-mainnet (1 Des 2026)', () {
      expect(SewaService.testnetBaseUrl, 'https://lsp.taobot.org/sewa');
      expect(
        SewaService.mainnetBaseUrl,
        'https://lsp.taobot.org/sewa-mainnet',
      );
      // Build uji berjalan sebagai testnet (AppConfig.isTestnet true).
      expect(SewaService.baseUrl, SewaService.testnetBaseUrl);
      expect(SewaService().enabled, isTrue);
    });
  });
}
