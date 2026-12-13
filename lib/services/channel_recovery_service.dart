import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'node_key.dart';
import 'recovery_sweep.dart';
import 'sewa_service.dart';

/// Layanan pemulihan saldo channel (rancangan §4, deteksi
/// berbantuan server keputusan NUX 12 Des 2026).
///
/// Alur: deteksi channel yatim bertanda tangan node → ambil
/// commitment tx → cocokkan output `to_remote` terhadap 2.000
/// script turunan seed SENDIRI (verifikasi wajib sebelum tanda
/// tangan) → cek konfirmasi + status output → bangun, tanda
/// tangani, dan siarkan sapuan lokal. Frasa/seed tidak pernah
/// keluar HP; yang dikirim hanya tanda tangan deteksi dan tx
/// sapuan yang sudah bertanda tangan. Server yang berbohong
/// soal nominal/outpoint tidak bisa mencuri: nominal diambil
/// dari output commitment itu sendiri dan tujuan sapuan alamat
/// dompet user sendiri.
///
/// Endpoint live testnet + mainnet (Manual Book e173–e175);
/// basis publik mengikuti [SewaService.baseUrl].

/// Keadaan satu channel yatim dari sudut layar pemulihan.
enum RecoveryChannelState {
  /// Channel masih terbuka di LSP (belum force-close): dana
  /// dipulihkan sesudah penutupan terkonfirmasi.
  open,

  /// Sudah tertutup tetapi tx penutup belum diketahui /
  /// belum disiarkan.
  waitingCloseTx,

  /// Commitment ada, output cocok, menunggu konfirmasi
  /// jaringan (mining terjadwal — bisa berhari-hari).
  waitingConfirmation,

  /// Siap disapu: commitment terkonfirmasi, output belum
  /// terpakai, nilai ekonomis.
  ready,

  /// Nilai output tidak ekonomis terhadap fee sapuan.
  tooSmall,

  /// Output sudah terpakai (sudah tersapu / selesai).
  alreadySwept,

  /// Sapuan sudah disiarkan sesi ini, menunggu konfirmasi.
  broadcast,

  /// Commitment tidak memuat output turunan seed user —
  /// data server tidak cocok; jangan sapu apa pun.
  unverified,
}

/// Satu channel yatim hasil deteksi + pengayaan on-chain.
class OrphanChannel {
  final String channelId;
  final String fundingTxid;
  final int fundingVout;

  /// Saldo klien nominal menurut server (pra-fee-commitment).
  /// Angka janji layar memakai nilai output commitment
  /// ([outputValueNusan]) bila sudah diketahui.
  final int serverBalanceNusan;
  final String serverStatus; // 'terbuka' | 'tertutup'
  final String? closingTxid;

  final RecoveryChannelState state;

  /// Output `to_remote` terverifikasi script turunan seed.
  final int? outputVout;
  final int? outputValueNusan;
  final RecoveryKey? matchedKey;
  final RecoveryScriptKind? matchedKind;

  /// Txid sapuan yang disiarkan sesi ini.
  final String? sweepTxid;

  const OrphanChannel({
    required this.channelId,
    required this.fundingTxid,
    required this.fundingVout,
    required this.serverBalanceNusan,
    required this.serverStatus,
    required this.closingTxid,
    required this.state,
    this.outputVout,
    this.outputValueNusan,
    this.matchedKey,
    this.matchedKind,
    this.sweepTxid,
  });

  /// Nilai yang ditampilkan: output commitment terverifikasi
  /// bila ada, selain itu nominal server.
  int get displayValueNusan => outputValueNusan ?? serverBalanceNusan;

  int get netNusan => displayValueNusan - recoverySweepFeeNusan;

  OrphanChannel copyWith({
    RecoveryChannelState? state,
    int? outputVout,
    int? outputValueNusan,
    RecoveryKey? matchedKey,
    RecoveryScriptKind? matchedKind,
    String? sweepTxid,
    String? closingTxid,
  }) {
    return OrphanChannel(
      channelId: channelId,
      fundingTxid: fundingTxid,
      fundingVout: fundingVout,
      serverBalanceNusan: serverBalanceNusan,
      serverStatus: serverStatus,
      closingTxid: closingTxid ?? this.closingTxid,
      state: state ?? this.state,
      outputVout: outputVout ?? this.outputVout,
      outputValueNusan: outputValueNusan ?? this.outputValueNusan,
      matchedKey: matchedKey ?? this.matchedKey,
      matchedKind: matchedKind ?? this.matchedKind,
      sweepTxid: sweepTxid ?? this.sweepTxid,
    );
  }

  static OrphanChannel? fromJson(Map<String, dynamic> json) {
    final channelId = json['channel_id'];
    final fundingTxid = json['funding_txid'];
    final fundingVout = json['funding_vout'];
    final saldo = json['saldo_klien_nusan'];
    final status = json['status'];
    final txPenutup = json['tx_penutup'];
    if (channelId is! String ||
        fundingTxid is! String ||
        fundingVout is! int ||
        saldo is! int ||
        status is! String) {
      return null;
    }
    return OrphanChannel(
      channelId: channelId,
      fundingTxid: fundingTxid,
      fundingVout: fundingVout,
      serverBalanceNusan: saldo,
      serverStatus: status,
      closingTxid: txPenutup is String ? txPenutup : null,
      state: status == 'terbuka'
          ? RecoveryChannelState.open
          : RecoveryChannelState.waitingCloseTx,
    );
  }
}

/// Kegagalan pemulihan dengan kode terstruktur; layar
/// menerjemahkannya ke pesan ramah, detail tidak bocor.
class RecoveryException implements Exception {
  final String code;
  const RecoveryException(this.code);
  @override
  String toString() => 'RecoveryException($code)';
}

class ChannelRecoveryService {
  ChannelRecoveryService({
    http.Client? client,
    required this.seedBytes,
    required this.nodeSecretKey,
    required this.hasPhrase,
    required this.isOfficialLsp,
    String? baseUrlOverride,
    int Function()? nowSeconds,
  }) : _client = client ?? http.Client(),
       _baseUrlOverride = baseUrlOverride,
       _nowSeconds =
           nowSeconds ?? (() => DateTime.now().millisecondsSinceEpoch ~/ 1000);

  final http.Client _client;

  /// Seed dompet 64 byte — hanya di memori, untuk derivasi
  /// kunci sapuan lokal.
  final List<int> seedBytes;

  /// Kunci rahasia node untuk tanda tangan deteksi.
  final Uint8List nodeSecretKey;

  /// Dompet berfrasa; legacy tanpa frasa = fitur tidak tersedia.
  final bool hasPhrase;

  /// Profil LSP resmi KMKS; deteksi v1 hanya mencakupnya.
  final bool isOfficialLsp;

  final String? _baseUrlOverride;
  final int Function() _nowSeconds;
  int _lastNonce = 0;

  Map<String, ({RecoveryKey key, RecoveryScriptKind kind})>? _scriptMap;

  /// Cache peta script antar-instance layanan (kunci: hash
  /// seed, bukan seed-nya) — derivasi 1.000 kunci tidak
  /// diulang tiap layanan dibuat ulang sesudah boot.
  static final Map<
    String,
    Map<String, ({RecoveryKey key, RecoveryScriptKind kind})>
  >
  _scriptMapCache = {};

  String get _baseUrl => _baseUrlOverride ?? SewaService.baseUrl;

  static const Duration _timeout = Duration(seconds: 15);

  /// Digest tanda tangan deteksi — byte sama persis dengan
  /// server: SHA256("ELNUX-channel-yatim:<node_id>:<nonce>").
  static Uint8List detectionDigest({
    required String nodeId,
    required int nonce,
  }) {
    final msg = 'ELNUX-channel-yatim:${nodeId.toLowerCase()}:$nonce';
    return Uint8List.fromList(sha256.convert(utf8.encode(msg)).bytes);
  }

  int _nextNonce() {
    final now = _nowSeconds();
    final nonce = now > _lastNonce ? now : _lastNonce + 1;
    _lastNonce = nonce;
    return nonce;
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } catch (_) {
      throw const RecoveryException('jaringan');
    }
    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(res.body);
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {
      decoded = null;
    }
    if (res.statusCode == 200 && decoded != null && decoded['ok'] == true) {
      return decoded;
    }
    final code = decoded?['error'];
    throw RecoveryException(code is String ? code : 'unknown');
  }

  /// Deteksi channel yatim milik [nodeId] (bertanda tangan node).
  Future<List<OrphanChannel>> detect(String nodeId) async {
    if (!hasPhrase) throw const RecoveryException('legacy');
    if (!isOfficialLsp) throw const RecoveryException('lsp_kustom');
    final nonce = _nextNonce();
    final signature = signPushTokenDigest(
      nodeSecretKey: nodeSecretKey,
      digest: detectionDigest(nodeId: nodeId, nonce: nonce),
    );
    final body = await _post('/channel-yatim', {
      'node_id': nodeId.toLowerCase(),
      'nonce': nonce,
      'tanda_tangan': signature,
    });
    final raw = body['channels'];
    if (raw is! List) throw const RecoveryException('unknown');
    return raw
        .whereType<Map<String, dynamic>>()
        .map(OrphanChannel.fromJson)
        .whereType<OrphanChannel>()
        .toList();
  }

  Future<Map<String, ({RecoveryKey key, RecoveryScriptKind kind})>>
  _scripts() async {
    final cached = _scriptMap;
    if (cached != null) return cached;
    final cacheKey = sha256.convert(seedBytes).toString();
    final shared = _scriptMapCache[cacheKey];
    if (shared != null) {
      _scriptMap = shared;
      return shared;
    }
    // 1.000 turunan + pubkey: hitung di isolate supaya UI
    // tidak membeku; hasil di-cache seumur aplikasi.
    final map = await compute(recoveryScriptMap, seedBytes);
    _scriptMap = map;
    _scriptMapCache[cacheKey] = map;
    return map;
  }

  /// Pengayaan on-chain satu channel tertutup: ambil commitment,
  /// cocokkan output, cek konfirmasi + status output.
  /// Channel terbuka dikembalikan apa adanya.
  Future<OrphanChannel> enrich(OrphanChannel channel) async {
    if (channel.serverStatus == 'terbuka') return channel;
    final closingTxid = channel.closingTxid;
    if (closingTxid == null || closingTxid.isEmpty) {
      return channel.copyWith(state: RecoveryChannelState.waitingCloseTx);
    }
    final txBody = await _post('/ambil-tx', {'txid': closingTxid});
    final txHex = txBody['tx_hex'];
    if (txHex is! String) throw const RecoveryException('unknown');
    final parsed = parseRawTx(txHex);
    if (parsed.txid != closingTxid.toLowerCase()) {
      return channel.copyWith(state: RecoveryChannelState.unverified);
    }
    final scripts = await _scripts();
    ParsedTxOutput? matchedOutput;
    ({RecoveryKey key, RecoveryScriptKind kind})? matched;
    for (final output in parsed.outputs) {
      final hit = scripts[output.scriptHex];
      if (hit != null) {
        matchedOutput = output;
        matched = hit;
        break;
      }
    }
    if (matchedOutput == null || matched == null) {
      return channel.copyWith(state: RecoveryChannelState.unverified);
    }
    final enriched = channel.copyWith(
      outputVout: matchedOutput.vout,
      outputValueNusan: matchedOutput.valueNusan,
      matchedKey: matched.key,
      matchedKind: matched.kind,
    );
    final statusOutput = await _post('/status-output', {
      'txid': closingTxid,
      'vout': matchedOutput.vout,
    });
    if (statusOutput['terpakai'] == true) {
      return enriched.copyWith(state: RecoveryChannelState.alreadySwept);
    }
    if (matchedOutput.valueNusan < recoveryMinSweepNusan) {
      return enriched.copyWith(state: RecoveryChannelState.tooSmall);
    }
    final statusTx = await _post('/status-tx', {'txid': closingTxid});
    if (statusTx['terkonfirmasi'] != true) {
      return enriched.copyWith(state: RecoveryChannelState.waitingConfirmation);
    }
    return enriched.copyWith(state: RecoveryChannelState.ready);
  }

  /// Deteksi + pengayaan semua channel. Kegagalan pengayaan
  /// satu channel tidak menggagalkan yang lain: channel itu
  /// tampil menunggu dengan nominal server.
  Future<List<OrphanChannel>> detectAndEnrich(String nodeId) async {
    final channels = await detect(nodeId);
    final out = <OrphanChannel>[];
    for (final channel in channels) {
      try {
        out.add(await enrich(channel));
      } on RecoveryException {
        out.add(channel);
      } catch (_) {
        out.add(channel);
      }
    }
    return out;
  }

  /// Sapu satu channel siap ke alamat on-chain user sendiri.
  /// Mengembalikan channel berkeadaan broadcast + txid sapuan.
  Future<OrphanChannel> sweep(
    OrphanChannel channel, {
    required String destAddress,
  }) async {
    final key = channel.matchedKey;
    final kind = channel.matchedKind;
    final vout = channel.outputVout;
    final value = channel.outputValueNusan;
    final closingTxid = channel.closingTxid;
    if (channel.state != RecoveryChannelState.ready ||
        key == null ||
        kind == null ||
        vout == null ||
        value == null ||
        closingTxid == null) {
      throw const RecoveryException('belum_siap');
    }
    // Cek ulang status output tepat sebelum siaran: idempoten,
    // tidak menyapu dua kali walau layar dibuka berulang.
    final statusOutput = await _post('/status-output', {
      'txid': closingTxid,
      'vout': vout,
    });
    if (statusOutput['terpakai'] == true) {
      return channel.copyWith(state: RecoveryChannelState.alreadySwept);
    }
    final sweepTx = buildSweepTx(
      commitmentTxid: closingTxid,
      vout: vout,
      valueNusan: value,
      key: key,
      kind: kind,
      destScript: scriptFromBech32Address(destAddress),
    );
    final body = await _post('/siarkan-tx', {'tx_hex': sweepTx.rawHex});
    final txid = body['txid'];
    return channel.copyWith(
      state: RecoveryChannelState.broadcast,
      sweepTxid: txid is String ? txid : sweepTx.txid,
    );
  }
}
