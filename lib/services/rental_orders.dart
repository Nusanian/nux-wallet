import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'sewa_service.dart';

/// Satu order sewa yang pernah dibuat dompet ini — disimpan lokal
/// supaya hitung mundur bisa tampil di kartu Kelola Channel dan
/// etalase bisa menampilkan sewa yang sedang berjalan, walau
/// aplikasi ditutup lalu dibuka lagi. Fail-open seperti store
/// lain: data rusak = daftar kosong, bukan crash.
class RentalRecord {
  const RentalRecord({
    required this.orderId,
    required this.packageId,
    required this.packageLabel,
    required this.capacityNusan,
    required this.feeNusan,
    required this.durationSecs,
    required this.userChannelId,
    required this.channelReadyAt,
    required this.expiresAt,
    required this.status,
    required this.updatedAtMs,
    required this.invoice,
  });

  final String orderId;
  final String packageId;
  final String packageLabel;
  final int capacityNusan;
  final int feeNusan;
  final int durationSecs;

  /// Hex user_channel_id — '' sebelum channel dibuka.
  final String userChannelId;
  final int? channelReadyAt;
  final int? expiresAt;
  final String status;
  final int updatedAtMs;

  /// Invoice fee (Bolt11) — disimpan supaya order yang ditinggal
  /// sebelum bayar bisa dilanjutkan dari etalase. Bukan rahasia
  /// (invoice publik LSP untuk fee order ini).
  final String invoice;

  factory RentalRecord.fromOrder(SewaOrder order, String packageLabel) {
    return RentalRecord(
      orderId: order.orderId,
      packageId: order.packageId,
      packageLabel: packageLabel,
      capacityNusan: order.capacityNusan,
      feeNusan: order.feeNusan,
      durationSecs: order.durationSecs,
      userChannelId: order.userChannelId,
      channelReadyAt: order.channelReadyAt,
      expiresAt: order.expiresAt,
      status: order.status,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      invoice: order.invoice,
    );
  }

  Map<String, dynamic> toJson() => {
    'order_id': orderId,
    'package_id': packageId,
    'package_label': packageLabel,
    'capacity_nusan': capacityNusan,
    'fee_nusan': feeNusan,
    'duration_secs': durationSecs,
    'user_channel_id': userChannelId,
    'channel_ready_at': channelReadyAt,
    'expires_at': expiresAt,
    'status': status,
    'updated_at_ms': updatedAtMs,
    'invoice': invoice,
  };

  static RentalRecord? fromJson(Map<String, dynamic> json) {
    final orderId = json['order_id'];
    final packageId = json['package_id'];
    final packageLabel = json['package_label'];
    final capacity = json['capacity_nusan'];
    final fee = json['fee_nusan'];
    final duration = json['duration_secs'];
    final userChannelId = json['user_channel_id'];
    final status = json['status'];
    final updatedAtMs = json['updated_at_ms'];
    if (orderId is! String ||
        packageId is! String ||
        packageLabel is! String ||
        capacity is! int ||
        fee is! int ||
        userChannelId is! String ||
        status is! String ||
        updatedAtMs is! int) {
      return null;
    }
    final ready = json['channel_ready_at'];
    final expires = json['expires_at'];
    final invoice = json['invoice'];
    return RentalRecord(
      orderId: orderId,
      packageId: packageId,
      packageLabel: packageLabel,
      capacityNusan: capacity,
      feeNusan: fee,
      durationSecs: duration is int ? duration : 0,
      userChannelId: userChannelId,
      channelReadyAt: ready is int ? ready : null,
      expiresAt: expires is int ? expires : null,
      status: status,
      updatedAtMs: updatedAtMs,
      // Record lama (sebelum invoice disimpan) → ''.
      invoice: invoice is String ? invoice : '',
    );
  }
}

/// Penyimpanan lokal order sewa (SharedPreferences, kunci
/// `rental_orders_v1`, terbaru dulu, paling banyak [maxKeep]).
class RentalOrderStore {
  static const String key = 'rental_orders_v1';
  static const int maxKeep = 20;

  Future<List<RentalRecord>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final out = <RentalRecord>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final record = RentalRecord.fromJson(item);
          if (record != null) out.add(record);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> upsert(RentalRecord record) async {
    final all = await load();
    final next = [
      record,
      ...all.where((r) => r.orderId != record.orderId),
    ].take(maxKeep).toList();
    await _save(next);
  }

  Future<void> remove(String orderId) async {
    final all = await load();
    await _save(all.where((r) => r.orderId != orderId).toList());
  }

  Future<void> _save(List<RentalRecord> records) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode(records.map((r) => r.toJson()).toList()),
      );
    } catch (_) {
      // Fail-open: sewa tetap jalan walau simpanan lokal gagal.
    }
  }

  /// Cari record sewa untuk satu channel (cocokkan hex
  /// user_channel_id, tanpa peka huruf). Null bila tidak ada.
  static RentalRecord? findByChannel(
    List<RentalRecord> all,
    String userChannelIdHex,
  ) {
    final want = userChannelIdHex.toLowerCase();
    if (want.isEmpty) return null;
    for (final record in all) {
      if (record.userChannelId.toLowerCase() == want) return record;
    }
    return null;
  }
}
