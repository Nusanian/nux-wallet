import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'node_key.dart';
import 'sewa_service.dart';

/// Parameter route hint invoice tahan dari endpoint hold-SCID
/// mesin sewa (Fase 1). Semua nilai datang dari server dan wajib
/// dipakai apa adanya: [holdScid] bisa berganti bila LSP
/// mendaftarkannya ulang, dan fee hint harus sama dengan fee
/// channel nyata LSP→penerima (kalau tidak, forward saat penerima
/// online gagal FeeInsufficient).
class HoldScidInfo {
  const HoldScidInfo({
    required this.holdScid,
    required this.cltvDelta,
    required this.lspNodeId,
    required this.feeBaseMsat,
    required this.feePropMillionths,
  });

  /// Short channel ID penahanan yang terdaftar untuk peer ini.
  final BigInt holdScid;

  /// `min_final_cltv_expiry_delta` invoice tahan (144).
  final int cltvDelta;

  /// Node ID LSP pemilik hold-SCID (hex 66 karakter).
  final String lspNodeId;

  /// Fee dasar route hint (msat) — fee routing biasa yang dibayar
  /// pengirim, sama seperti invoice biasa; penerima utuh.
  final int feeBaseMsat;

  /// Fee proporsional route hint (per sejuta).
  final int feePropMillionths;

  static bool _isHex66(String v) =>
      v.length == 66 && RegExp(r'^[0-9a-fA-F]+$').hasMatch(v);

  /// Urai badan sukses `200 {"ok":true,...}`; null bila bentuknya
  /// tidak persis kontrak — parameter hint yang setengah dikenal
  /// tidak boleh dipakai membuat invoice (jatuh ke invoice biasa).
  static HoldScidInfo? fromJson(Map<String, dynamic> json) {
    final holdScid = json['hold_scid'];
    final cltvDelta = json['cltv_delta'];
    final lspNodeId = json['lsp_node_id'];
    final feeBase = json['fee_base_msat'];
    final feeProp = json['fee_prop_millionths'];
    if (holdScid is! int ||
        holdScid <= 0 ||
        cltvDelta is! int ||
        cltvDelta <= 0 ||
        lspNodeId is! String ||
        !_isHex66(lspNodeId) ||
        feeBase is! int ||
        feeBase < 0 ||
        feeProp is! int ||
        feeProp < 0) {
      return null;
    }
    return HoldScidInfo(
      holdScid: BigInt.from(holdScid),
      cltvDelta: cltvDelta,
      lspNodeId: lspNodeId.toLowerCase(),
      feeBaseMsat: feeBase,
      feePropMillionths: feeProp,
    );
  }
}

/// Hasil ambil hold-SCID: [info] terisi bila sukses; selain itu
/// [errorCode] membawa kode server ('no_hold_scid',
/// 'lsp_tidak_terjangkau', 'invalid_signature', 'replay',
/// 'rate_limited', 'ctrl_error', 'lsp_kustom', 'jaringan',
/// 'unknown') untuk catatan jujur di log/detail. Kegagalan TIDAK
/// PERNAH dilempar: pemanggil jatuh ke invoice biasa.
typedef HoldScidFetchResult = ({HoldScidInfo? info, String? errorCode});

/// Klien endpoint publik hold-SCID mesin sewa.
///
/// Kontrak (mesin sewa v0.5.2): `POST {basis}/hold-scid` dengan
/// basis mengikuti pola [SewaService.baseUrl] (`/sewa` testnet,
/// `/sewa-mainnet` mainnet). Badan `{"node_id", "nonce",
/// "tanda_tangan"}`; tanda tangan = ECDSA secp256k1 atas
/// SHA256(UTF-8("ELNUX-hold-scid:" + node_id_huruf_kecil + ":"
/// + nonce_desimal)), 64 byte compact (r||s) hex, kunci publik =
/// node_id — pola yang sama dengan push-token/channel-yatim,
/// nonce unix yang monoton naik sebagai anti-replay.
///
/// Hanya LSP resmi KMKS yang punya endpoint ini. Custom LSP
/// ([isOfficialLsp] false) tidak pernah ditanya: hasilnya
/// langsung 'lsp_kustom' dan layar Terima jatuh ke invoice biasa
/// tanpa menjanjikan perlindungan offline.
///
/// [nodeSecretKey] (32 byte, turunan seed — lihat `node_key.dart`)
/// hanya dipegang di memori; yang dikirim hanya tanda tangannya.
class HoldScidService {
  HoldScidService({
    http.Client? client,
    required this.nodeSecretKey,
    required this.isOfficialLsp,
    String? baseUrlOverride,
    int Function()? nowSeconds,
  }) : _client = client ?? http.Client(),
       _baseUrlOverride = baseUrlOverride,
       _nowSeconds =
           nowSeconds ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000);

  final http.Client _client;

  /// Kunci rahasia node (32 byte) — hanya di memori.
  final Uint8List nodeSecretKey;

  /// Profil LSP resmi KMKS; endpoint hold-SCID hanya ada di sana.
  final bool isOfficialLsp;

  final String? _baseUrlOverride;
  final int Function() _nowSeconds;
  int _lastNonce = 0;

  String get _baseUrl => _baseUrlOverride ?? SewaService.baseUrl;

  static const Duration _timeout = Duration(seconds: 10);

  /// Digest tanda tangan hold-SCID — byte sama persis dengan
  /// server: SHA256("ELNUX-hold-scid:<node_id>:<nonce>"),
  /// node_id huruf kecil. Prefix domain WAJIB.
  static Uint8List holdScidDigest({
    required String nodeId,
    required int nonce,
  }) {
    final msg = 'ELNUX-hold-scid:${nodeId.toLowerCase()}:$nonce';
    return Uint8List.fromList(sha256.convert(utf8.encode(msg)).bytes);
  }

  int _nextNonce() {
    final now = _nowSeconds();
    final nonce = now > _lastNonce ? now : _lastNonce + 1;
    _lastNonce = nonce;
    return nonce;
  }

  /// Ambil hold-SCID segar untuk [nodeId] (hex 66 karakter).
  /// Dipanggil tiap membuat invoice tahan — SCID bisa berganti
  /// bila di-register ulang, jadi tidak pernah di-cache.
  /// Tidak pernah melempar.
  Future<HoldScidFetchResult> fetchHoldScid(String nodeId) async {
    if (!isOfficialLsp) {
      return (info: null, errorCode: 'lsp_kustom');
    }
    if (nodeId.length != 66) {
      return (info: null, errorCode: 'bad_node_id');
    }
    final nonce = _nextNonce();
    final signature = signPushTokenDigest(
      nodeSecretKey: nodeSecretKey,
      digest: holdScidDigest(nodeId: nodeId, nonce: nonce),
    );
    http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$_baseUrl/hold-scid'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'node_id': nodeId.toLowerCase(),
              'nonce': nonce,
              'tanda_tangan': signature,
            }),
          )
          .timeout(_timeout);
    } catch (e) {
      debugPrint('[hold-scid] jaringan gagal: $e');
      return (info: null, errorCode: 'jaringan');
    }
    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(res.body);
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {
      decoded = null;
    }
    if (res.statusCode == 200 && decoded != null && decoded['ok'] == true) {
      final info = HoldScidInfo.fromJson(decoded);
      if (info != null) return (info: info, errorCode: null);
      debugPrint('[hold-scid] respons 200 tidak sesuai kontrak');
      return (info: null, errorCode: 'unknown');
    }
    final code = decoded?['error'];
    final errorCode = code is String && code.isNotEmpty
        ? code
        : switch (res.statusCode) {
            404 => 'no_hold_scid',
            401 => 'invalid_signature',
            429 => 'rate_limited',
            502 => 'ctrl_error',
            503 => 'lsp_tidak_terjangkau',
            _ => 'unknown',
          };
    debugPrint(
      '[hold-scid] gagal ambil SCID: HTTP ${res.statusCode} '
      '($errorCode) — jatuh ke invoice biasa',
    );
    return (info: null, errorCode: errorCode);
  }
}
