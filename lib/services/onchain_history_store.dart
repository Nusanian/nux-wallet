import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Satu kiriman on-chain dari aplikasi ini — dicatat lokal di HP
/// sesudah siaran berhasil (permintaan NUX 14 Des 2026: riwayat
/// list di bawah layar Dompet On-chain, simpan lokal saja).
///
/// Yang dicatat hanya yang diketahui aplikasi saat mengirim:
/// txid, nominal tujuan, alamat tujuan, waktu kirim. Status
/// konfirmasi TIDAK disimpan di sini — layar membacanya dari
/// riwayat pembayaran node (PaymentKind_Onchain) yang sudah ada,
/// jadi statusnya selalu segar tanpa server baru.
class OnchainSendRecord {
  const OnchainSendRecord({
    required this.txid,
    required this.amountSats,
    required this.address,
    required this.sentAtMs,
    this.sendAll = false,
  });

  final String txid;

  /// Nominal yang diterima tujuan (nusan utuh). Untuk kirim
  /// semua ini PERKIRAAN saat konfirmasi (saldo − perkiraan
  /// biaya); fee pasti bisa lebih kecil sehingga tujuan
  /// menerima sedikit lebih banyak.
  final BigInt amountSats;
  final String address;

  /// Waktu siaran (epoch milidetik, jam HP).
  final int sentAtMs;
  final bool sendAll;

  Map<String, Object?> toJson() => {
    'txid': txid,
    'amountSats': amountSats.toString(),
    'address': address,
    'sentAtMs': sentAtMs,
    'sendAll': sendAll,
  };

  static OnchainSendRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final txid = raw['txid'];
    final amount = BigInt.tryParse('${raw['amountSats']}');
    final address = raw['address'];
    final sentAtMs = raw['sentAtMs'];
    if (txid is! String || txid.isEmpty) return null;
    if (amount == null) return null;
    if (address is! String || address.isEmpty) return null;
    if (sentAtMs is! int) return null;
    return OnchainSendRecord(
      txid: txid,
      amountSats: amount,
      address: address,
      sentAtMs: sentAtMs,
      sendAll: raw['sendAll'] == true,
    );
  }
}

/// Penyimpanan riwayat kirim on-chain lokal (SharedPreferences),
/// terikat ID node seperti alamat deposit: dompet lain (frasa
/// lain / profil jaringan berganti) tidak mewarisi riwayat
/// dompet sebelumnya. Kiriman sebelum fitur ini ada tidak
/// direkonstruksi — daftar mulai dari kiriman pertama sesudahnya.
class OnchainHistoryStore {
  static const String historyKey = 'onchain_send_history';
  static const String nodeIdKey = 'onchain_send_history_node';

  /// Batas catatan tersimpan; yang tertua dibuang.
  static const int maxRecords = 100;

  Future<List<OnchainSendRecord>> load({required String nodeId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(nodeIdKey) != nodeId) return const [];
      final raw = prefs.getString(historyKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .map(OnchainSendRecord.fromJson)
          .whereType<OnchainSendRecord>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Tambah satu catatan di depan (terbaru dulu). Txid yang sama
  /// tidak dicatat dua kali.
  Future<void> add({
    required String nodeId,
    required OnchainSendRecord record,
  }) async {
    try {
      final existing = await load(nodeId: nodeId);
      final next = [
        record,
        ...existing.where((r) => r.txid != record.txid),
      ].take(maxRecords).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(nodeIdKey, nodeId);
      await prefs.setString(
        historyKey,
        jsonEncode(next.map((r) => r.toJson()).toList()),
      );
    } catch (_) {
      // Pencatatan gagal tidak boleh menggagalkan kiriman yang
      // sudah disiarkan; riwayat lokal hanya catatan bantu.
    }
  }
}
