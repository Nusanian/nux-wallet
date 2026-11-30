import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nux_wallet/services/rental_orders.dart';
import 'package:nux_wallet/services/sewa_service.dart';

const _order = SewaOrder(
  orderId: 'sewa-abc123',
  packageId: 'kecil-7',
  buyerNodeId: '02aa',
  capacityNusan: 25000,
  durationSecs: 604800,
  feeNusan: 2500,
  invoice: 'lntn2500...',
  paymentHash: 'ab12',
  status: 'active',
  userChannelId: '324866683965752351048921409200041487816',
  channelReadyAt: 1796308207,
  expiresAt: 1796913007,
  createdAt: 1796308000,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RentalOrderStore', () {
    test('upsert + load pulang-pergi', () async {
      final store = RentalOrderStore();
      await store.upsert(RentalRecord.fromOrder(_order, 'Kecil — 7 hari'));
      final all = await store.load();
      expect(all.length, 1);
      expect(all[0].orderId, 'sewa-abc123');
      expect(all[0].packageLabel, 'Kecil — 7 hari');
      expect(all[0].userChannelId,
          '324866683965752351048921409200041487816');
      expect(all[0].expiresAt, 1796913007);
    });

    test('upsert order yang sama memperbarui, bukan menduplikasi',
        () async {
      final store = RentalOrderStore();
      await store.upsert(RentalRecord.fromOrder(_order, 'Kecil — 7 hari'));
      final closed = SewaOrder(
        orderId: 'sewa-abc123',
        packageId: 'kecil-7',
        buyerNodeId: '02aa',
        capacityNusan: 25000,
        durationSecs: 604800,
        feeNusan: 2500,
        invoice: 'lntn2500...',
        paymentHash: 'ab12',
        status: 'closed',
        userChannelId: '324866683965752351048921409200041487816',
        channelReadyAt: 1796308207,
        expiresAt: 1796913007,
        createdAt: 1796308000,
      );
      await store.upsert(RentalRecord.fromOrder(closed, 'Kecil — 7 hari'));
      final all = await store.load();
      expect(all.length, 1);
      expect(all[0].status, 'closed');
    });

    test('remove menghapus order itu saja', () async {
      final store = RentalOrderStore();
      await store.upsert(RentalRecord.fromOrder(_order, 'Kecil — 7 hari'));
      await store.upsert(
        RentalRecord.fromOrder(
          const SewaOrder(
            orderId: 'sewa-lain',
            packageId: 'jumbo-30',
            buyerNodeId: '02aa',
            capacityNusan: 1000000000,
            durationSecs: 2592000,
            feeNusan: 100000000,
            invoice: 'lntn...',
            paymentHash: 'ef56',
            status: 'active',
            userChannelId: '999',
            channelReadyAt: null,
            expiresAt: null,
            createdAt: 1796308000,
          ),
          'Jumbo — 30 hari',
        ),
      );
      await store.remove('sewa-abc123');
      final all = await store.load();
      expect(all.length, 1);
      expect(all[0].orderId, 'sewa-lain');
    });

    test('JSON rusak -> daftar kosong (fail-open)', () async {
      SharedPreferences.setMockInitialValues({
        RentalOrderStore.key: 'bukan json {',
      });
      final store = RentalOrderStore();
      expect(await store.load(), isEmpty);
    });

    test('findByChannel cocok tanpa peka huruf', () async {
      final store = RentalOrderStore();
      await store.upsert(RentalRecord.fromOrder(_order, 'Kecil — 7 hari'));
      final all = await store.load();
      final found = RentalOrderStore.findByChannel(
        all,
        '324866683965752351048921409200041487816'.toUpperCase(),
      );
      expect(found, isNotNull);
      expect(found!.orderId, 'sewa-abc123');
      expect(
        RentalOrderStore.findByChannel(all, '000'),
        isNull,
      );
      expect(RentalOrderStore.findByChannel(all, ''), isNull);
    });
  });

  group('RentalRecord.fromJson', () {
    test('JSON lama tanpa expires_at tetap terbaca', () {
      final record = RentalRecord.fromJson(
        jsonDecode(
          '{"order_id":"sewa-lama","package_id":"kecil-7",'
          '"package_label":"Kecil — 7 hari","capacity_nusan":25000,'
          '"fee_nusan":2500,"user_channel_id":"","status":'
          '"awaiting_payment","updated_at_ms":1796308000000}',
        ) as Map<String, dynamic>,
      );
      expect(record, isNotNull);
      expect(record!.expiresAt, isNull);
      expect(record.userChannelId, '');
    });
  });
}
