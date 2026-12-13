import 'dart:convert';
import 'dart:typed_data';

import 'package:bip39/bip39.dart' as bip39;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nux_wallet/services/channel_recovery_service.dart';
import 'package:nux_wallet/services/node_key.dart';
import 'package:nux_wallet/services/recovery_sweep.dart';

final _seed = bip39.mnemonicToSeed(
  'legal winner thank year wave sausage worth useful legal winner '
  'thank yellow',
);
final _nodeSecret = deriveNodeSecretKey(_seed);
final _nodeId = nodeIdFromSecretKey(_nodeSecret);

/// Tx commitment palsu: 1 input dummy, output 0 dummy LSP,
/// output 1 script emas idx 74 senilai 4.749.276.
({String txid, String hex}) _commitment() {
  final key = deriveRecoveryKey(_seed, 74);
  final bytes = BytesBuilder()
    ..add([2, 0, 0, 0]) // version
    ..addByte(1) // 1 input
    ..add(List.filled(32, 0xaa))
    ..add([0, 0, 0, 0]) // vout
    ..addByte(0) // scriptSig
    ..add([0xff, 0xff, 0xff, 0xff]) // sequence
    ..addByte(2) // 2 output
    ..add(_u64(250000))
    ..addByte(34)
    ..add(
      hexToBytes(
        '0020c53f3470fa4f9c9f9a33dd041b9123a755b24b1d0d26f6d42e44cdbbf2c1fe7d',
      ),
    )
    ..add(_u64(4749276))
    ..addByte(key.p2wpkhScript.length)
    ..add(key.p2wpkhScript)
    ..add([0, 0, 0, 0]); // locktime
  final hex = bytesToHex(bytes.toBytes());
  return (txid: parseRawTx(hex).txid, hex: hex);
}

Uint8List _u64(int v) {
  final out = Uint8List(8);
  out.buffer.asByteData().setUint64(0, v, Endian.little);
  return out;
}

http.Response _json(Map<String, dynamic> body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'Content-Type': 'application/json'},
  );
}

ChannelRecoveryService _service(
  MockClient client, {
  bool hasPhrase = true,
  bool isOfficialLsp = true,
}) {
  return ChannelRecoveryService(
    client: client,
    seedBytes: _seed,
    nodeSecretKey: _nodeSecret,
    hasPhrase: hasPhrase,
    isOfficialLsp: isOfficialLsp,
    baseUrlOverride: 'https://contoh.test/sewa',
    nowSeconds: () => 1800000000,
  );
}

void main() {
  test('deteksi: tanda tangan + parse daftar channel', () async {
    Map<String, dynamic>? sent;
    final client = MockClient((req) async {
      expect(req.url.path, '/sewa/channel-yatim');
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return _json({
        'ok': true,
        'node_id': _nodeId,
        'channels': [
          {
            'channel_id': 'ab' * 32,
            'funding_txid': 'cd' * 32,
            'funding_vout': 0,
            'saldo_klien_nusan': 4750000,
            'status': 'tertutup',
            'tx_penutup': 'ef' * 32,
          },
        ],
      });
    });
    final channels = await _service(client).detect(_nodeId);
    expect(channels.single.serverBalanceNusan, 4750000);
    expect(channels.single.state, RecoveryChannelState.waitingCloseTx);
    expect(sent!['node_id'], _nodeId);
    expect(sent!['nonce'], 1800000000);
    final expectedSig = signPushTokenDigest(
      nodeSecretKey: _nodeSecret,
      digest: ChannelRecoveryService.detectionDigest(
        nodeId: _nodeId,
        nonce: 1800000000,
      ),
    );
    expect(sent!['tanda_tangan'], expectedSig);
  });

  test('deteksi: 401 invalid_signature + 503 terstruktur', () async {
    final c401 = MockClient(
      (_) async => _json({'ok': false, 'error': 'invalid_signature'}, 401),
    );
    await expectLater(
      _service(c401).detect(_nodeId),
      throwsA(
        isA<RecoveryException>().having(
          (e) => e.code,
          'code',
          'invalid_signature',
        ),
      ),
    );
    final c503 = MockClient(
      (_) async => _json({'ok': false, 'error': 'lsp_tidak_terjangkau'}, 503),
    );
    await expectLater(
      _service(c503).detect(_nodeId),
      throwsA(
        isA<RecoveryException>().having(
          (e) => e.code,
          'code',
          'lsp_tidak_terjangkau',
        ),
      ),
    );
  });

  test('legacy + LSP kustom ditolak sebelum jaringan', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return _json({'ok': true, 'channels': []});
    });
    await expectLater(
      _service(client, hasPhrase: false).detect(_nodeId),
      throwsA(isA<RecoveryException>()),
    );
    await expectLater(
      _service(client, isOfficialLsp: false).detect(_nodeId),
      throwsA(isA<RecoveryException>()),
    );
    expect(called, isFalse);
  });

  group('pengayaan + sapuan', () {
    OrphanChannel channel(String closingTxid) => OrphanChannel(
      channelId: 'ab' * 32,
      fundingTxid: 'cd' * 32,
      fundingVout: 0,
      serverBalanceNusan: 4750000,
      serverStatus: 'tertutup',
      closingTxid: closingTxid,
      state: RecoveryChannelState.waitingCloseTx,
    );

    MockClient mock({
      required bool confirmed,
      required bool spent,
      void Function(String path, Map<String, dynamic> body)? onCall,
    }) {
      final commitment = _commitment();
      return MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        onCall?.call(req.url.path, body);
        switch (req.url.path) {
          case '/sewa/ambil-tx':
            return _json({
              'ok': true,
              'txid': commitment.txid,
              'tx_hex': commitment.hex,
            });
          case '/sewa/status-output':
            return _json({
              'ok': true,
              'terpakai': spent,
              'tx_pemakai': spent ? 'ff' * 32 : null,
            });
          case '/sewa/status-tx':
            return _json({
              'ok': true,
              'txid': commitment.txid,
              'terkonfirmasi': confirmed,
              'tinggi_blok': confirmed ? 73887 : null,
            });
          case '/sewa/siarkan-tx':
            final parsed = parseRawTx(body['tx_hex'] as String);
            return _json({'ok': true, 'txid': parsed.txid});
          default:
            return _json({'ok': false, 'error': 'unknown'}, 404);
        }
      });
    }

    test('siap: output cocok, nominal dari commitment', () async {
      final commitment = _commitment();
      final enriched = await _service(mock(confirmed: true, spent: false))
          .enrich(channel(commitment.txid));
      expect(enriched.state, RecoveryChannelState.ready);
      expect(enriched.outputVout, 1);
      expect(enriched.outputValueNusan, 4749276);
      expect(enriched.netNusan, 4748276);
      expect(enriched.matchedKey!.index, 74);
    });

    test('menunggu konfirmasi + sudah tersapu', () async {
      final commitment = _commitment();
      final waiting = await _service(mock(confirmed: false, spent: false))
          .enrich(channel(commitment.txid));
      expect(waiting.state, RecoveryChannelState.waitingConfirmation);
      final swept = await _service(mock(confirmed: true, spent: true))
          .enrich(channel(commitment.txid));
      expect(swept.state, RecoveryChannelState.alreadySwept);
    });

    test('sapuan disiarkan; cek ulang idempoten', () async {
      final commitment = _commitment();
      final service = _service(mock(confirmed: true, spent: false));
      final ready = await service.enrich(channel(commitment.txid));
      final result = await service.sweep(
        ready,
        destAddress: 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
      );
      expect(result.state, RecoveryChannelState.broadcast);
      expect(result.sweepTxid, isNotNull);
      // Output kini terpakai: sapuan kedua tidak disiarkan lagi.
      final service2 = _service(mock(confirmed: true, spent: true));
      final again = await service2.sweep(
        ready,
        destAddress: 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
      );
      expect(again.state, RecoveryChannelState.alreadySwept);
    });
  });
}
