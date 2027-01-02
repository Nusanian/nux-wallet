import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../l10n/app_localizations.dart';

/// Paket sewa channel dari mesin sewa (`GET /paket`).
class SewaPackage {
  const SewaPackage({
    required this.id,
    required this.label,
    required this.capacityNusan,
    required this.durationSecs,
    required this.feeNusan,
  });

  final String id;
  final String label;
  final int capacityNusan;
  final int durationSecs;
  final int feeNusan;

  /// Durasi dalam hari utuh (604800 → 7, 2592000 → 30).
  int get durationDays => durationSecs ~/ 86400;

  static SewaPackage? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final label = json['label'];
    final capacity = json['capacity_nusan'];
    final duration = json['duration_secs'];
    final fee = json['fee_nusan'];
    if (id is! String ||
        label is! String ||
        capacity is! int ||
        duration is! int ||
        fee is! int) {
      return null;
    }
    return SewaPackage(
      id: id,
      label: label,
      capacityNusan: capacity,
      durationSecs: duration,
      feeNusan: fee,
    );
  }
}

/// Order sewa dari mesin sewa (bentuk `public_order` server).
class SewaOrder {
  const SewaOrder({
    required this.orderId,
    required this.packageId,
    required this.buyerNodeId,
    required this.capacityNusan,
    required this.durationSecs,
    required this.feeNusan,
    required this.invoice,
    required this.paymentHash,
    required this.status,
    required this.userChannelId,
    this.channelId = '',
    required this.channelReadyAt,
    required this.expiresAt,
    required this.createdAt,
  });

  final String orderId;
  final String packageId;
  final String buyerNodeId;
  final int capacityNusan;
  final int durationSecs;
  final int feeNusan;
  final String invoice;
  final String paymentHash;
  final String status;

  /// Hex user_channel_id (kunci stabil channel) — '' sebelum channel
  /// dibuka (status awaiting_payment/paid).
  final String userChannelId;

  /// Hex channel_id — sama di kedua sisi channel, kunci label
  /// sewa di Kelola Channel. '' sebelum channel dibuka.
  final String channelId;

  /// Epoch detik channel siap / kedaluwarsa — null sebelum aktif.
  final int? channelReadyAt;
  final int? expiresAt;
  final int createdAt;

  bool get isTerminal => status == 'closed' || status == 'cancelled';

  static int? _epoch(dynamic v) => v is int ? v : null;

  static SewaOrder? fromJson(Map<String, dynamic> json) {
    final orderId = json['order_id'];
    final packageId = json['package_id'];
    final buyer = json['buyer_node_id'];
    final capacity = json['capacity_nusan'];
    final duration = json['duration_secs'];
    final fee = json['fee_nusan'];
    final invoice = json['invoice'];
    final paymentHash = json['payment_hash'];
    final status = json['status'];
    final createdAt = json['created_at'];
    if (orderId is! String ||
        packageId is! String ||
        buyer is! String ||
        capacity is! int ||
        duration is! int ||
        fee is! int ||
        invoice is! String ||
        paymentHash is! String ||
        status is! String ||
        createdAt is! int) {
      return null;
    }
    final userChannelId = json['user_channel_id'];
    final channelId = json['channel_id'];
    return SewaOrder(
      orderId: orderId,
      packageId: packageId,
      buyerNodeId: buyer,
      capacityNusan: capacity,
      durationSecs: duration,
      feeNusan: fee,
      invoice: invoice,
      paymentHash: paymentHash,
      status: status,
      userChannelId: userChannelId is String ? userChannelId : '',
      channelId: channelId is String ? channelId : '',
      channelReadyAt: _epoch(json['channel_ready_at']),
      expiresAt: _epoch(json['expires_at']),
      createdAt: createdAt,
    );
  }
}

/// Galat mesin sewa yang bisa dipetakan ke pesan pengguna.
/// [code]: 'jaringan', 'too_many_orders', 'insufficient_treasury',
/// 'bad_package', 'bad_buyer', 'ctrl_error', 'unknown'.
class SewaException implements Exception {
  const SewaException(this.code, [this.message = '']);

  final String code;
  final String message;

  @override
  String toString() => 'SewaException($code): $message';
}

/// Langkah alur sewa di UI (dipetakan dari status server).
enum RentalStep {
  awaitingPayment,
  paid,
  opening,
  active,
  closing,
  done,
  failed,
}

/// Status server → langkah UI. Status tak dikenal = menunggu bayar
/// (fail-open: jangan matikan alur karena satu status baru).
RentalStep rentalStepFromStatus(String status) {
  switch (status) {
    case 'awaiting_payment':
      return RentalStep.awaitingPayment;
    case 'paid':
      return RentalStep.paid;
    case 'opening':
      return RentalStep.opening;
    case 'active':
      return RentalStep.active;
    case 'closing':
    case 'force_closing':
    case 'timelocked':
      return RentalStep.closing;
    case 'closed':
      return RentalStep.done;
    case 'cancelled':
      return RentalStep.failed;
    default:
      return RentalStep.awaitingPayment;
  }
}

/// Bagian hitung mundur sewa (murni, beruji): hari/jam/menit sisa
/// sampai [expiresAtEpoch] (epoch detik). [expired] true bila
/// sudah lewat.
({int days, int hours, int minutes, bool expired}) rentalRemainingParts({
  required int expiresAtEpoch,
  required DateTime now,
}) {
  final sisa = DateTime.fromMillisecondsSinceEpoch(expiresAtEpoch * 1000)
      .difference(now);
  if (sisa.isNegative) {
    return (days: 0, hours: 0, minutes: 0, expired: true);
  }
  return (
    days: sisa.inDays,
    hours: sisa.inHours % 24,
    minutes: sisa.inMinutes % 60,
    expired: false,
  );
}

/// Nama paket sewa mengikuti bahasa aplikasi (NUX, 30 Nov 2026).
///
/// Server mengirim `id` stabil ("kecil-7") + label berbahasa
/// Indonesia; label yang tampil dirangkai dari nama tier lokal +
/// durasi lokal ("Small — 7 days"). Tier tak dikenal (paket baru
/// dari server) → label server sebagai cadangan, bukan crash.
String rentalLocalizedLabel(
  AppLocalizations l10n,
  String packageId,
  int durationSecs,
  String fallbackLabel,
) {
  final tier = switch (packageId.split('-').first) {
    'kecil' => l10n.rentalTierKecil,
    'sedang' => l10n.rentalTierSedang,
    'besar' => l10n.rentalTierBesar,
    'raksasa' => l10n.rentalTierRaksasa,
    'paus' => l10n.rentalTierPaus,
    'jumbo' => l10n.rentalTierJumbo,
    'kolosal' => l10n.rentalTierKolosal,
    'titan' => l10n.rentalTierTitan,
    'legenda' => l10n.rentalTierLegenda,
    _ => null,
  };
  if (tier == null) return fallbackLabel;
  return '$tier — ${l10n.rentalDays(durationSecs ~/ 86400)}';
}

/// Klien HTTP mesin sewa channel ELNUX.
///
/// Endpoint publik `https://lsp.taobot.org/sewa` melayani TESTNET
/// (mesin di 127.0.0.1:18020); `https://lsp.taobot.org/sewa-mainnet`
/// melayani MAINNET (mesin di 127.0.0.1:18021, live 1 Des 2026).
/// Etalase tampil di kedua kulit (keputusan NUX 1 Des 2026 —
/// pengumuman publik mainnet menunggu treasury 3.000 NUX
/// terkonfirmasi; sebelum itu jangan ada order beneran: order
/// `paid` yang treasury-nya belum terisi parkir tanpa jalan
/// keluar mandiri sampai channel bisa dibuka).
class SewaService {
  SewaService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String testnetBaseUrl = 'https://lsp.taobot.org/sewa';

  static const String mainnetBaseUrl =
      'https://lsp.taobot.org/sewa-mainnet';

  static String get baseUrl =>
      AppConfig.isTestnet ? testnetBaseUrl : mainnetBaseUrl;

  bool get enabled => baseUrl.isNotEmpty;

  static const Duration _timeout = Duration(seconds: 10);

  /// Daftar paket dari server (sumber kebenaran harga — JANGAN
  /// hardcode harga di aplikasi). Null bila gagal (fail-open:
  /// etalase menampilkan kartu coba-lagi, bukan crash).
  Future<List<SewaPackage>?> fetchPackages() async {
    if (!enabled) return null;
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/paket'))
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;
      final raw = body['packages'];
      if (raw is! List) return null;
      final out = <SewaPackage>[];
      for (final item in raw) {
        if (item is Map<String, dynamic>) {
          final pkg = SewaPackage.fromJson(item);
          if (pkg != null) out.add(pkg);
        }
      }
      return out;
    } catch (e) {
      debugPrint('[sewa] fetchPackages gagal: $e');
      return null;
    }
  }

  /// Buat order sewa baru. Melempar [SewaException] bila server
  /// menolak (409: terlalu banyak order / treasury tidak cukup)
  /// atau jaringan gagal. Kapasitas/durasi diambil dari [package]
  /// (respons 201 tidak membawanya) supaya layar menunggu bisa
  /// menampilkan angka paket tanpa panggilan tambahan.
  Future<SewaOrder> createOrder({
    required SewaPackage package,
    required String buyerNodeId,
  }) async {
    if (!enabled) {
      throw const SewaException('unknown', 'layanan sewa tidak aktif');
    }
    http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$baseUrl/sewa'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'package_id': package.id,
              'buyer_node_id': buyerNodeId,
            }),
          )
          .timeout(_timeout);
    } catch (e) {
      debugPrint('[sewa] createOrder jaringan gagal: $e');
      throw const SewaException('jaringan');
    }
    if (res.statusCode == 201) {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        // Respons 201 membawa invoice + order_id (bukan bentuk
        // public_order penuh) — bangun order dari sana.
        final orderId = body['order_id'];
        final invoice = body['invoice'];
        final paymentHash = body['payment_hash'];
        final amount = body['amount_nusan'];
        if (orderId is String &&
            invoice is String &&
            paymentHash is String &&
            amount is int) {
          return SewaOrder(
            orderId: orderId,
            packageId: package.id,
            buyerNodeId: buyerNodeId,
            capacityNusan: package.capacityNusan,
            durationSecs: package.durationSecs,
            feeNusan: amount,
            invoice: invoice,
            paymentHash: paymentHash,
            status: 'awaiting_payment',
            userChannelId: '',
            channelReadyAt: null,
            expiresAt: null,
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          );
        }
      }
      throw const SewaException('unknown', 'respons order tidak dikenal');
    }
    throw _errorFromResponse(res);
  }

  /// Status order terbaru. Null bila order tidak dikenal (404)
  /// atau jaringan gagal — pemanggil mempertahankan status lama
  /// dan mencoba lagi (polling fail-open).
  ///
  /// Bentuk jalurnya `/sewa/sewa/{id}` (baseUrl sudah berakhir
  /// `/sewa`, ditambah `/sewa/{id}`): nginx `location /sewa/`
  /// memotong satu awalan `/sewa/` sebelum meneruskan ke mesin,
  /// yang rutenya `/sewa/{id}` — terverifikasi live 30 Nov 2026
  /// (GET order jumbo-30 lama mengembalikan 200 di jalur ini).
  Future<SewaOrder?> fetchOrder(String orderId) async {
    if (!enabled) return null;
    try {
      final res = await _client
          .get(Uri.parse('$baseUrl/sewa/$orderId'))
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;
      return SewaOrder.fromJson(body);
    } catch (e) {
      debugPrint('[sewa] fetchOrder gagal: $e');
      return null;
    }
  }

  /// Daftar order non-terminal milik satu pembeli (node id) —
  /// jalan masuk order lama yang dibuat sebelum etalase ada,
  /// tanpa perlu ID order satu-satu. Daftar kosong bila belum
  /// ada order, server menolak, atau jaringan gagal (fail-open:
  /// pemanggil mempertahankan simpanan lokal).
  Future<List<SewaOrder>> fetchOrders(String buyerNodeId) async {
    if (!enabled) return const [];
    try {
      final res = await _client
          .get(Uri.parse(
              '$baseUrl/daftar?buyer=${Uri.encodeComponent(buyerNodeId)}'))
          .timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return const [];
      final orders = body['orders'];
      if (orders is! List) return const [];
      return orders
          .whereType<Map<String, dynamic>>()
          .map(SewaOrder.fromJson)
          .whereType<SewaOrder>()
          .toList();
    } catch (e) {
      debugPrint('[sewa] fetchOrders gagal: $e');
      return const [];
    }
  }

  SewaException _errorFromResponse(http.Response res) {
    String code = 'unknown';
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic> && body['error'] is String) {
        code = body['error'] as String;
      }
    } catch (_) {
      // Badan bukan JSON — pakai kode dari status HTTP.
    }
    switch (res.statusCode) {
      case 400:
        if (code == 'bad_package' || code == 'bad_buyer') {
          return SewaException(code);
        }
        return const SewaException('unknown');
      case 409:
        if (code == 'too_many_orders' ||
            code == 'insufficient_treasury') {
          return SewaException(code);
        }
        return const SewaException('unknown');
      case 502:
        return const SewaException('ctrl_error');
      default:
        return SewaException(code == 'unknown' ? 'unknown' : code);
    }
  }
}
