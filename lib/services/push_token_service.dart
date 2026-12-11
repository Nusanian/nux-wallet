import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'node_key.dart';

/// Endpoint registrasi token push (Fase 2, mesin sewa v0.4.0) —
/// dipilih dari jaringan profil LSP aktif. Testnet dan mainnet
/// adalah jalur terpisah dengan basis data token masing-masing.
String pushTokenEndpoint({required bool isTestnet}) => isTestnet
    ? 'https://lsp.taobot.org/sewa/push-token'
    : 'https://lsp.taobot.org/sewa-mainnet/push-token';

/// Hasil registrasi push-token. Kegagalan TIDAK PERNAH dilempar
/// sebagai exception: pemanggil (main.dart) memperlakukannya
/// sebagai "coba lagi diam-diam di konek berikutnya" — dompet
/// tidak boleh terblokir oleh registrasi yang gagal.
enum PushTokenRegistrationResult {
  /// Server menjawab 200 — token terdaftar (upsert).
  registered,

  /// 401 — tanda tangan tidak cocok dengan node_id. Ini bug
  /// (bukan kondisi jaringan): jangan di-retry membabi buta.
  invalidSignature,

  /// 400 — input buruk (mis. node_id bukan hex 66 karakter).
  badRequest,

  /// 5xx / jawaban tak dikenal dari server.
  serverError,

  /// Tanpa koneksi / timeout / galat transport.
  networkError,
}

/// Registrasi token FCM ke mesin sewa (Fase 3).
///
/// Kontrak (Fase 2, `sewa_server.py::verify_push_token_signature`):
/// badan `{"node_id", "fcm_token", "tanda_tangan"}`; tanda tangan =
/// ECDSA secp256k1 atas SHA256("ELNUX-push-token:" + node_id + ":"
/// + fcm_token), 64 byte compact (r||s) hex, kunci publik =
/// node_id. Re-registrasi menimpa (mendukung rotasi token FCM).
///
/// [nodeSecretKey] (32 byte, turunan seed — lihat `node_key.dart`)
/// hanya dipegang di memori; tidak pernah disimpan, dicatat di
/// log, atau dikirim — yang dikirim hanya tanda tangannya.
class PushTokenService {
  PushTokenService({http.Client? client, required this.nodeSecretKey})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Kunci rahasia node (32 byte) — hanya di memori.
  final Uint8List nodeSecretKey;

  /// Daftarkan [fcmToken] untuk [nodeId] (hex 66 karakter) ke
  /// endpoint jaringan [isTestnet]. Tidak pernah melempar.
  Future<PushTokenRegistrationResult> register({
    required String nodeId,
    required String fcmToken,
    required bool isTestnet,
  }) async {
    if (nodeId.length != 66 || fcmToken.isEmpty) {
      return PushTokenRegistrationResult.badRequest;
    }
    final digest = pushTokenDigest(nodeId: nodeId, fcmToken: fcmToken);
    final signature = signPushTokenDigest(
      nodeSecretKey: nodeSecretKey,
      digest: digest,
    );
    try {
      final resp = await _client
          .post(
            Uri.parse(pushTokenEndpoint(isTestnet: isTestnet)),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'node_id': nodeId.toLowerCase(),
              'fcm_token': fcmToken,
              'tanda_tangan': signature,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200) {
        return PushTokenRegistrationResult.registered;
      }
      if (resp.statusCode == 401) {
        return PushTokenRegistrationResult.invalidSignature;
      }
      if (resp.statusCode == 400) {
        return PushTokenRegistrationResult.badRequest;
      }
      return PushTokenRegistrationResult.serverError;
    } catch (_) {
      return PushTokenRegistrationResult.networkError;
    }
  }
}
