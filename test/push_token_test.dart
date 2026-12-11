import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nux_wallet/services/node_key.dart';
import 'package:nux_wallet/services/push_token_service.dart';

/// Vektor uji Fase 3 — semuanya dihitung dari sumber kebenaran di
/// luar Dart, BUKAN dari implementasi yang sedang diuji:
///
/// - Vektor node Rust: program referensi kecil yang menjalankan
///   crate `lightning` 0.2.0 asli (versi yang dipakai fork) dengan
///   rantai `Xpriv::new_master(seed 64 byte)` → `KeysManager::new`
///   untuk seed uji byte 0x00..0x3f.
/// - Vektor pubkey/digest/tanda tangan: kode server Fase 2 sendiri
///   (`sewa_server.py` + `test_sewa_server.py`) — priv uji
///   0x1234…cdef0, token "fcm-token-uji", tanda tangan RFC 6979.
///   Tanda tangan itu SUDAH diverifikasi diterima
///   `verify_push_token_signature` di sisi server (VERIFY=True).
///
/// Bila ada test di sini yang gagal, JANGAN "memperbaiki" nilai
/// harapannya tanpa memeriksa ulang sumber kebenaran itu — nilai
/// ini adalah kontrak dengan server dan dengan node LDK.

Uint8List _hex(String s) {
  final out = Uint8List(s.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(s.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

String _hexOf(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

// Kunci privat uji server (test_sewa_server.py::_TEST_PRIV —
// konstanta uji publik, BUKAN kunci dompet siapa pun).
const _testPrivHex =
    '123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef0';
// Node id dari kunci itu (dihitung _test_pubkey_hex server).
const _testNodeHex =
    '03192d7e7a302bd4ff27f48d7852621e0d3cb863a6dd67dd44e0314a25a3aa8668';
const _testToken = 'fcm-token-uji';
// Digest kontrak untuk pasangan di atas.
const _testDigestHex =
    'ce26033573fa72534fe87eed8e7719cab8d039de0881178f605e29e23fde98ad';
// Tanda tangan RFC 6979 atas digest itu (diterima verifier server).
const _testSigHex =
    '97a6727f10d43f90c2c7baa3fc9991821418a5ec47d8689aa7423d3456d09236'
    '126667d816642137aee17128c247f8867358f7617653c857724c909003f8328a';

// Seed uji vektor Rust: byte 0x00..0x3f.
final _rustSeed = Uint8List.fromList(List<int>.generate(64, (i) => i));
const _rustLdkSeedHex =
    'd39334c77f6f46233b80b4d06e982a3de4635de11923af076ebf8aa42fc2ef4f';
const _rustNodeSecretHex =
    'df68ea227fdde5725dec737fc744b5f9ec85da1f30014c3286042b24403c1d5b';
const _rustNodeIdHex =
    '025475fe1e264c953c8a199f4b357a8ee565b84c3452bbfc314318e43dcbb2de28';

void main() {
  group('pushTokenDigest', () {
    test('byte persis kontrak server', () {
      final digest = pushTokenDigest(
        nodeId: _testNodeHex,
        fcmToken: _testToken,
      );
      expect(_hexOf(digest), _testDigestHex);
    });

    test('node_id dinormalkan ke huruf kecil', () {
      final digest = pushTokenDigest(
        nodeId: _testNodeHex.toUpperCase(),
        fcmToken: _testToken,
      );
      expect(_hexOf(digest), _testDigestHex);
    });
  });

  group('compressedPublicKeyHex', () {
    test('pubkey dari kunci privat uji server', () {
      expect(
        compressedPublicKeyHex(_hex(_testPrivHex)),
        _testNodeHex,
      );
    });
  });

  group('signPushTokenDigest', () {
    test('tanda tangan RFC 6979 persis vektor server', () {
      final sig = signPushTokenDigest(
        nodeSecretKey: _hex(_testPrivHex),
        digest: _hex(_testDigestHex),
      );
      expect(sig, _testSigHex);
    });

    test('deterministik: dua kali memberi hasil sama', () {
      final a = signPushTokenDigest(
        nodeSecretKey: _hex(_testPrivHex),
        digest: _hex(_testDigestHex),
      );
      final b = signPushTokenDigest(
        nodeSecretKey: _hex(_testPrivHex),
        digest: _hex(_testDigestHex),
      );
      expect(a, b);
    });
  });

  group('deriveNodeSecretKey (rantai LDK)', () {
    test('ldk_seed_bytes perantara sama dengan referensi Rust', () {
      expect(_hexOf(deriveLdkSeed(_rustSeed)), _rustLdkSeedHex);
    });

    test('node_secret sama dengan referensi Rust', () {
      expect(
        _hexOf(deriveNodeSecretKey(_rustSeed)),
        _rustNodeSecretHex,
      );
    });

    test('node_id sama dengan referensi Rust', () {
      expect(
        nodeIdFromSecretKey(deriveNodeSecretKey(_rustSeed)),
        _rustNodeIdHex,
      );
    });

    test('seed bukan 64 byte ditolak', () {
      expect(() => deriveNodeSecretKey(Uint8List(32)), throwsArgumentError);
    });
  });

  group('pushTokenEndpoint', () {
    test('testnet dan mainnet jalurnya terpisah', () {
      expect(
        pushTokenEndpoint(isTestnet: true),
        'https://lsp.taobot.org/sewa/push-token',
      );
      expect(
        pushTokenEndpoint(isTestnet: false),
        'https://lsp.taobot.org/sewa-mainnet/push-token',
      );
    });
  });

  group('PushTokenService.register', () {
    late List<http.BaseRequest> requests;

    PushTokenService serviceWith(MockClient client) =>
        PushTokenService(client: client, nodeSecretKey: _hex(_testPrivHex));

    setUp(() {
      requests = [];
    });

    test('sukses 200 mengirim badan kontrak persis', () async {
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({'ok': true, 'node_id': _testNodeHex}),
          200,
        );
      });
      final result = await serviceWith(client).register(
        nodeId: _testNodeHex,
        fcmToken: _testToken,
        isTestnet: true,
      );
      expect(result, PushTokenRegistrationResult.registered);
      expect(requests, hasLength(1));
      final req = requests.single as http.Request;
      expect(req.url.toString(), pushTokenEndpoint(isTestnet: true));
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      expect(body['node_id'], _testNodeHex);
      expect(body['fcm_token'], _testToken);
      // Tanda tangan di badan = vektor yang diterima verifier server.
      expect(body['tanda_tangan'], _testSigHex);
    });

    test('mainnet memakai endpoint mainnet', () async {
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response('{"ok": true}', 200);
      });
      final result = await serviceWith(client).register(
        nodeId: _testNodeHex,
        fcmToken: _testToken,
        isTestnet: false,
      );
      expect(result, PushTokenRegistrationResult.registered);
      expect(
        (requests.single as http.Request).url.toString(),
        pushTokenEndpoint(isTestnet: false),
      );
    });

    test('401 menjadi invalidSignature, 400 badRequest, 500 serverError',
        () async {
      Future<PushTokenRegistrationResult> run(int status) async {
        final client = MockClient(
          (_) async => http.Response('{}', status),
        );
        return serviceWith(client).register(
          nodeId: _testNodeHex,
          fcmToken: _testToken,
          isTestnet: true,
        );
      }

      expect(
        await run(401),
        PushTokenRegistrationResult.invalidSignature,
      );
      expect(await run(400), PushTokenRegistrationResult.badRequest);
      expect(await run(500), PushTokenRegistrationResult.serverError);
    });

    test('galat transport menjadi networkError, tidak melempar', () async {
      final client = MockClient((_) async {
        throw http.ClientException('putus');
      });
      final result = await serviceWith(client).register(
        nodeId: _testNodeHex,
        fcmToken: _testToken,
        isTestnet: true,
      );
      expect(result, PushTokenRegistrationResult.networkError);
    });

    test('node_id pendek / token kosong tidak memanggil HTTP', () async {
      final client = MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      });
      final service = serviceWith(client);
      expect(
        await service.register(
          nodeId: '02ab',
          fcmToken: _testToken,
          isTestnet: true,
        ),
        PushTokenRegistrationResult.badRequest,
      );
      expect(
        await service.register(
          nodeId: _testNodeHex,
          fcmToken: '',
          isTestnet: true,
        ),
        PushTokenRegistrationResult.badRequest,
      );
      expect(requests, isEmpty);
    });
  });
}
