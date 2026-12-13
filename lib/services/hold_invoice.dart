import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Catatan lokal invoice tahan + bukti "sempat tertahan".
///
/// Pembayaran invoice tahan berjenis Bolt11 biasa di catatan node
/// (bukan Bolt11Jit), jadi riwayat tidak bisa membacanya dari
/// jenis pembayaran. ELNUX mencatat lokal per payment hash saat
/// invoice tahan dibuat (pola saved-invoices/routeTag):
/// [HoldInvoiceStore] menyimpan hash → epoch detik pembuatan.
///
/// Terima tahan yang online tampil normal tanpa label. Penanda
/// "sempat tertahan" hanya dipasang bila buktinya ada di data
/// lokal — mekanisme persisnya di [qualifyingHeldHashes]. Tanpa
/// bukti itu aplikasi tidak mengklaim apa-apa: label adalah
/// keterangan riwayat, bukan janji.

/// Encode peta hash → epoch pembuatan menjadi string JSON.
String encodeHoldInvoiceRecords(Map<String, int> records) =>
    jsonEncode(records);

/// Decode string simpanan menjadi peta hash → epoch pembuatan.
///
/// Fail-open total (pola decodePaymentNotes): masukan rusak/bukan
/// peta → peta kosong; entri yang kuncinya bukan hash hex 64
/// karakter atau nilainya bukan epoch positif dibuang satu per
/// satu, bukan menggagalkan sisanya.
Map<String, int> decodeHoldInvoiceRecords(String? raw) {
  if (raw == null || raw.isEmpty) return <String, int>{};
  Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    return <String, int>{};
  }
  if (decoded is! Map) return <String, int>{};
  final out = <String, int>{};
  for (final entry in decoded.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key is String && key.length == 64 && value is int && value > 0) {
      out[key] = value;
    }
  }
  return out;
}

/// Penyimpanan catatan invoice tahan di SharedPreferences
/// (hash hex → epoch detik pembuatan). Pola sama seperti
/// PaymentNoteStore: fail-open, kegagalan tulis ditelan —
/// catatan adalah lapisan tampilan riwayat, tidak boleh
/// menggagalkan pembuatan invoice.
class HoldInvoiceStore {
  static const String storageKey = 'hold_invoices_v1';

  /// Batas simpanan: catatan terlama terbuang lebih dulu.
  static const int maxKeep = 500;

  /// Muat seluruh catatan (peta hash hex → epoch pembuatan).
  Future<Map<String, int>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return decodeHoldInvoiceRecords(prefs.getString(storageKey));
    } catch (_) {
      return <String, int>{};
    }
  }

  /// Catat invoice tahan [paymentHashHex] yang dibuat pada
  /// [createdEpochSecs].
  Future<void> save(String paymentHashHex, int createdEpochSecs) async {
    if (paymentHashHex.length != 64 || createdEpochSecs <= 0) return;
    try {
      final records = await loadAll();
      records.remove(paymentHashHex);
      records[paymentHashHex] = createdEpochSecs;
      while (records.length > maxKeep) {
        records.remove(records.keys.first);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, encodeHoldInvoiceRecords(records));
    } catch (_) {
      // Gagal simpan = pembayaran ini tampil tanpa kemungkinan
      // penanda tertahan, seperti invoice biasa.
    }
  }
}

/// Garis dasar pembayaran masuk yang sudah pernah terlihat
/// berhasil, disimpan antar-sesi aplikasi.
///
/// Deteksi "sempat tertahan" butuh membedakan pembayaran yang
/// BARU berhasil di sesi ini dari riwayat lama yang memang sudah
/// berhasil sebelum aplikasi dibuka. Himpunan di memori saja
/// tidak cukup: pembayaran tertahan yang diteruskan begitu
/// aplikasi dibuka bisa sudah berstatus berhasil pada bacaan
/// pertama, dan garis dasar dalam-memori akan menelannya sebagai
/// riwayat lama. Karena itu himpunannya disimpan: yang berhasil
/// tetapi belum ada di simpanan adalah yang baru.
///
/// Bacaan pertama sesudah fitur ini ada ([primed] false) hanya
/// mengisi garis dasar tanpa menandai apa pun — jalur riwayat
/// lama tidak bisa dibuktikan lagi.
class SeenSucceededStore {
  static const String storageKey = 'seen_succeeded_inbound_v1';

  /// Batas simpanan hash (yang terlama terbuang lebih dulu).
  static const int maxKeep = 500;

  /// Muat garis dasar. [primed] false berarti belum pernah
  /// disimpan (fitur baru / simpanan rusak) — pemanggil wajib
  /// mengisi garis dasar dulu tanpa menandai apa pun.
  Future<({bool primed, Set<String> seen})> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null) return (primed: false, seen: <String>{});
      final decoded = jsonDecode(raw);
      if (decoded is! List) return (primed: false, seen: <String>{});
      return (
        primed: true,
        seen: decoded.whereType<String>().where((h) => h.length == 64).toSet(),
      );
    } catch (_) {
      return (primed: false, seen: <String>{});
    }
  }

  /// Simpan garis dasar [seen] (urutan sisipan dipertahankan
  /// untuk pemotongan [maxKeep]).
  Future<void> save(Iterable<String> seen) async {
    try {
      final list = seen.where((h) => h.length == 64).toList();
      final trimmed = list.length > maxKeep
          ? list.sublist(list.length - maxKeep)
          : list;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, jsonEncode(trimmed));
    } catch (_) {
      // Gagal simpan = sesi berikut mengisi ulang garis dasar;
      // penanda tertahan bisa terlewat, tidak pernah salah pasang.
    }
  }
}

/// Jendela sesudah aplikasi dibuka (detik) di mana pembayaran
/// tertahan yang diteruskan LSP mendarat: node start + sambung
/// ulang peer + forward HTLC. Lima menit longgar untuk boot
/// lambat/jaringan buruk, tetapi cukup sempit supaya pembayaran
/// yang dikirim pengirim jauh sesudah aplikasi dibuka (penerima
/// online, tidak pernah tertahan) tidak ikut tertandai.
const int heldMarkWindowSecs = 300;

/// Hash pembayaran yang terbukti "sempat tertahan LSP saat
/// aplikasi tertutup" dari data lokal.
///
/// Syaratnya bertumpuk, semuanya harus terpenuhi:
/// 1. Invoice-nya invoice tahan yang tercatat lokal
///    ([holdCreatedEpochByHash]) dan dibuat SEBELUM sesi aplikasi
///    ini dimulai ([sessionStartEpoch]) — jadi aplikasi memang
///    sempat tertutup/dibuka kembali sesudah invoice dibuat.
/// 2. Pembayarannya BARU terlihat berhasil di sesi ini
///    ([freshSucceededHashes] = berhasil sekarang tetapi tidak
///    ada di garis dasar antar-sesi [SeenSucceededStore]) —
///    bukan riwayat lama yang sudah berhasil sejak dulu.
/// 3. Cap waktu berhasilnya ([succeededTimestampByHash], dari
///    catatan node) jatuh di dalam [heldMarkWindowSecs] pertama
///    sesudah aplikasi dibuka — pola HTLC tertahan yang
///    diteruskan begitu node tersambung lagi.
///
/// Batas jujurnya: data lokal tidak memuat waktu pengirim
/// mengirim pembayaran, jadi pembayaran yang kebetulan dikirim
/// pengirim tepat di jendela yang sama sesudah penerima membuka
/// aplikasi tidak bisa dibedakan dari HTLC tertahan. Jendela
/// sempit + syarat invoice dari sesi sebelumnya membuat sisa
/// kemungkinan itu kecil, dan arah salahnya hanya label riwayat
/// — bukan dana. Di luar syarat ini aplikasi diam: terima tahan
/// online tampil normal tanpa penanda.
Set<String> qualifyingHeldHashes({
  required Map<String, int> holdCreatedEpochByHash,
  required Set<String> freshSucceededHashes,
  required Map<String, int> succeededTimestampByHash,
  required int sessionStartEpoch,
  int windowSecs = heldMarkWindowSecs,
}) {
  final out = <String>{};
  for (final hash in freshSucceededHashes) {
    final created = holdCreatedEpochByHash[hash];
    if (created == null || created >= sessionStartEpoch) continue;
    final succeededAt = succeededTimestampByHash[hash];
    if (succeededAt == null) continue;
    if (succeededAt < sessionStartEpoch ||
        succeededAt > sessionStartEpoch + windowSecs) {
      continue;
    }
    out.add(hash);
  }
  return out;
}
