import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/lib.dart';
import 'package:nux_wallet/services/csv_export.dart';
import 'package:nux_wallet/services/hold_invoice.dart';
import 'package:nux_wallet/services/hold_scid_service.dart';
import 'package:nux_wallet/services/lsp_service.dart';
import 'package:nux_wallet/services/node_key.dart';
import 'package:nux_wallet/services/payment_notes.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _hash = 'ab' * 32;
final _secret = Uint8List.fromList(List.generate(32, (i) => i + 1));
final _nodeId = nodeIdFromSecretKey(_secret);
const _lspNodeId =
    '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

const _successJson =
    '{"ok":true,"node_id":"$_lspNodeId",'
    '"hold_scid":81234567890123456,"cltv_delta":144,'
    '"lsp_node_id":"$_lspNodeId","fee_base_msat":1000,'
    '"fee_prop_millionths":0}';

HoldScidService _service(
  http.Client client, {
  bool isOfficialLsp = true,
  int Function()? nowSeconds,
}) {
  return HoldScidService(
    client: client,
    nodeSecretKey: _secret,
    isOfficialLsp: isOfficialLsp,
    baseUrlOverride: 'https://contoh.test/sewa',
    nowSeconds: nowSeconds ?? () => 1796308000,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('chooseReceiveInvoiceRoute jalur tahan', () {
    test('ruang cukup + SCID tersedia: tahan', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.from(15006000),
          holdScidAvailable: true,
        ),
        ReceiveInvoiceRoute.hold,
      );
    });

    test('ruang cukup + SCID gagal diambil: biasa (fallback)', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.from(15006000),
          holdScidAvailable: false,
        ),
        ReceiveInvoiceRoute.regular,
      );
    });

    test('ruang kurang: tetap JIT walau SCID tersedia', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.from(4999999),
          holdScidAvailable: true,
        ),
        ReceiveInvoiceRoute.jit,
      );
    });

    test('amountless: tetap JIT walau SCID tersedia', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: null,
          usableInboundCapacityMsat: BigInt.from(100000000),
          holdScidAvailable: true,
        ),
        ReceiveInvoiceRoute.jit,
      );
    });
  });

  group('holdInvoiceExpirySecsFor', () {
    test('pilihan 1 jam dinaikkan ke 24 jam', () {
      expect(holdInvoiceExpirySecsFor(3600), 86400);
    });

    test('pilihan 30 jam (NuxP2P) dipertahankan', () {
      expect(holdInvoiceExpirySecsFor(108000), 108000);
    });

    test('pilihan 2 hari dipertahankan', () {
      expect(holdInvoiceExpirySecsFor(172800), 172800);
    });
  });

  group('HoldScidService.fetchHoldScid', () {
    test('sukses: parameter terurai, badan bertanda tangan node', () async {
      Map<String, dynamic>? sentBody;
      String? sentPath;
      final service = _service(
        MockClient((request) async {
          sentPath = request.url.path;
          sentBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(_successJson, 200);
        }),
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(result.errorCode, isNull);
      final info = result.info!;
      expect(info.holdScid, BigInt.from(81234567890123456));
      expect(info.cltvDelta, 144);
      expect(info.lspNodeId, _lspNodeId);
      expect(info.feeBaseMsat, 1000);
      expect(info.feePropMillionths, 0);
      expect(sentPath, '/sewa/hold-scid');
      expect(sentBody!['node_id'], _nodeId.toLowerCase());
      expect(sentBody!['nonce'], 1796308000);
      // Tanda tangan persis ECDSA atas digest berprefix domain.
      expect(
        sentBody!['tanda_tangan'],
        signPushTokenDigest(
          nodeSecretKey: _secret,
          digest: HoldScidService.holdScidDigest(
            nodeId: _nodeId,
            nonce: 1796308000,
          ),
        ),
      );
    });

    test('nonce monoton naik walau jam tidak bergerak', () async {
      final nonces = <int>[];
      final service = _service(
        MockClient((request) async {
          nonces.add(
            (jsonDecode(request.body) as Map<String, dynamic>)['nonce'] as int,
          );
          return http.Response(_successJson, 200);
        }),
      );
      await service.fetchHoldScid(_nodeId);
      await service.fetchHoldScid(_nodeId);
      expect(nonces, [1796308000, 1796308001]);
    });

    test('404 no_hold_scid: info null, kode server diteruskan', () async {
      final service = _service(
        MockClient(
          (_) async =>
              http.Response('{"ok":false,"error":"no_hold_scid"}', 404),
        ),
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(result.info, isNull);
      expect(result.errorCode, 'no_hold_scid');
    });

    test('503 lsp_tidak_terjangkau: info null', () async {
      final service = _service(
        MockClient(
          (_) async =>
              http.Response('{"ok":false,"error":"lsp_tidak_terjangkau"}', 503),
        ),
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(result.info, isNull);
      expect(result.errorCode, 'lsp_tidak_terjangkau');
    });

    test('401 invalid_signature dan 429 rate_limited', () async {
      final s401 = _service(
        MockClient(
          (_) async =>
              http.Response('{"ok":false,"error":"invalid_signature"}', 401),
        ),
      );
      expect(
        (await s401.fetchHoldScid(_nodeId)).errorCode,
        'invalid_signature',
      );
      final s429 = _service(
        MockClient(
          (_) async =>
              http.Response('{"ok":false,"error":"rate_limited"}', 429),
        ),
      );
      expect((await s429.fetchHoldScid(_nodeId)).errorCode, 'rate_limited');
    });

    test('jaringan gagal: kode jaringan, tidak melempar', () async {
      final service = _service(
        MockClient((_) async => throw Exception('offline')),
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(result.info, isNull);
      expect(result.errorCode, 'jaringan');
    });

    test('custom LSP: tidak bertanya ke jaringan sama sekali', () async {
      var called = false;
      final service = _service(
        MockClient((_) async {
          called = true;
          return http.Response(_successJson, 200);
        }),
        isOfficialLsp: false,
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(called, isFalse);
      expect(result.info, isNull);
      expect(result.errorCode, 'lsp_kustom');
    });

    test('respons 200 rusak bentuknya: tidak dipakai', () async {
      final service = _service(
        MockClient(
          (_) async => http.Response(
            '{"ok":true,"hold_scid":0,"cltv_delta":144,'
            '"lsp_node_id":"$_lspNodeId","fee_base_msat":1000,'
            '"fee_prop_millionths":0}',
            200,
          ),
        ),
      );
      final result = await service.fetchHoldScid(_nodeId);
      expect(result.info, isNull);
      expect(result.errorCode, 'unknown');
    });
  });

  group('qualifyingHeldHashes', () {
    const sessionStart = 1796400000;

    Set<String> run({
      Map<String, int>? records,
      Set<String>? fresh,
      Map<String, int>? ts,
    }) {
      return qualifyingHeldHashes(
        holdCreatedEpochByHash: records ?? {_hash: sessionStart - 3600},
        freshSucceededHashes: fresh ?? {_hash},
        succeededTimestampByHash: ts ?? {_hash: sessionStart + 60},
        sessionStartEpoch: sessionStart,
      );
    }

    test('invoice sesi lalu + baru berhasil di jendela buka: tertahan', () {
      expect(run(), {_hash});
    });

    test('invoice dibuat sesi ini: tidak ditandai (online)', () {
      expect(run(records: {_hash: sessionStart + 10}), isEmpty);
    });

    test('berhasil jauh sesudah aplikasi dibuka: tidak ditandai', () {
      expect(run(ts: {_hash: sessionStart + 3600}), isEmpty);
    });

    test('bukan pembayaran baru (sudah di garis dasar): tidak', () {
      expect(run(fresh: <String>{}), isEmpty);
    });

    test('bukan invoice tahan tercatat: tidak ditandai', () {
      expect(run(records: <String, int>{}), isEmpty);
    });

    test('cap waktu sebelum sesi ini: tidak ditandai', () {
      expect(run(ts: {_hash: sessionStart - 60}), isEmpty);
    });
  });

  group('HoldInvoiceStore + SeenSucceededStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('catatan invoice tahan bertahan lintas instance', () async {
      await HoldInvoiceStore().save(_hash, 1796308000);
      expect(await HoldInvoiceStore().loadAll(), {_hash: 1796308000});
    });

    test('hash/epoch tidak sah tidak disimpan', () async {
      await HoldInvoiceStore().save('abc', 1796308000);
      await HoldInvoiceStore().save(_hash, 0);
      expect(await HoldInvoiceStore().loadAll(), isEmpty);
    });

    test('decode rusak fail-open, entri rusak dibuang', () {
      expect(decodeHoldInvoiceRecords('bukan json'), isEmpty);
      expect(
        decodeHoldInvoiceRecords(
          '{"$_hash":123,"pendek":5,"${'cd' * 32}":"x"}',
        ),
        {_hash: 123},
      );
    });

    test('garis dasar: belum primed → primed sesudah simpan', () async {
      final store = SeenSucceededStore();
      final first = await store.load();
      expect(first.primed, isFalse);
      await store.save([_hash]);
      final second = await SeenSucceededStore().load();
      expect(second.primed, isTrue);
      expect(second.seen, {_hash});
    });
  });

  group('label riwayat tertahan', () {
    test('tag held: penanda kecil ⚡ ⏸', () {
      expect(
        historyRowTag(isJit: false, isOnchain: false, routeTag: 'held'),
        '⚡ ⏸',
      );
    });

    test('JIT tetap ⚡ JIT walau ada tag held', () {
      expect(
        historyRowTag(isJit: true, isOnchain: false, routeTag: 'held'),
        '⚡ JIT',
      );
    });

    test('tanpa tag: petir polos seperti sebelumnya', () {
      expect(
        historyRowTag(isJit: false, isOnchain: false, routeTag: null),
        '⚡',
      );
    });

    test('CSV: jenis Lightning (held by LSP)', () {
      final payment = PaymentDetails(
        id: PaymentId(data: Uint8List.fromList([7])),
        kind: PaymentKind_Bolt11(
          hash: PaymentHash(
            data: U8Array32(Uint8List.fromList(List.filled(32, 0xAB))),
          ),
        ),
        amountMsat: BigInt.from(5000000),
        direction: PaymentDirection.inbound,
        status: PaymentStatus.succeeded,
        latestUpdateTimestamp: BigInt.from(1762000000),
      );
      final csv = buildTransactionsCsv([payment], routeTags: {_hash: 'held'});
      expect(csv, contains('Lightning (held by LSP)'));
    });
  });
}
