/// Penyensor log node (ldk_node.log) sebelum dibagikan.
///
/// "Bagikan Log" membagikan berkas log mentah — di dalamnya ada
/// pengenal yang mengaitkan log ke dompet & pembayaran pemiliknya
/// (lihat analisis log pengguna 3 Des 2026): ID node sendiri +
/// peer, hash pembayaran, txid, ID channel, alamat on-chain, dan
/// alamat IP peer. Dana TIDAK bisa dicuri dari log (tidak ada
/// seed/kunci/preimage di sana), tetapi identitas + riwayat
/// keuangannya terbaca siapa saja — jadi log mentah hanya aman
/// dikirim privat ke pengembang, bukan ditempel di tempat publik.
///
/// Fungsi ini menyensor pengenal itu dan membiarkan sisanya utuh:
/// stempel waktu, jalur modul, teks error, dan NOMINAL tetap ada
/// (nominal diperlukan untuk men-debug masalah pembayaran —
/// "kirim X, yang sampai Y" — dan sendirian tidak mengidentifikasi
/// siapa pun). Yang disensor:
///
/// * invoice Lightning utuh (`ln…`) → `[invoice]`
/// * alamat on-chain bech32 (`nu1…`) → `[address]`
/// * ID node / pubkey terkompresi (66 heksa) → `[node]`
/// * hash 64 heksa (hash pembayaran, txid, ID channel, hash blok,
///   preimage bila pernah tercatat) → `[hash]`
/// * alamat IPv4 (dengan port bila ada) → `[ip]`
///
/// Urutan penting: invoice dulu (isinya mengandung heksa yang
/// kalau disensor duluan akan memotong invoice), lalu alamat,
/// lalu heksa, lalu IP. Fungsi ini murni (tanpa I/O) supaya
/// mudah diuji — lihat test/log_redaction_test.dart.
library;

/// Sensor [log] dan kembalikan hasilnya; masukan kosong → kosong.
String redactNodeLog(String log) {
  if (log.isEmpty) return log;
  var out = log;
  // Invoice Lightning utuh — polanya `ln` + HRP + data bech32.
  // Jalur modul `lightning::ln::…` tidak ikut: sesudah `ln` di
  // sana ada `::`, bukan 20+ karakter alfanumerik.
  out = out.replaceAllMapped(
    RegExp(r'\bln[0-9a-z]{20,}\b', caseSensitive: false),
    (_) => '[invoice]',
  );
  // Alamat on-chain bech32 (Nusacoin: awalan `nu1`).
  out = out.replaceAllMapped(
    RegExp(r'\bnu1[0-9a-z]{20,}\b', caseSensitive: false),
    (_) => '[address]',
  );
  // ID node / pubkey terkompresi: 66 karakter heksa.
  out = out.replaceAllMapped(
    RegExp(r'\b[0-9a-f]{66}\b', caseSensitive: false),
    (_) => '[node]',
  );
  // Hash 64 heksa: hash pembayaran, txid, ID channel, hash blok.
  // Batas kata mencegah pola ini memakan potongan heksa yang
  // lebih panjang (mis. sisa 66 heksa di atas sudah diganti).
  out = out.replaceAllMapped(
    RegExp(r'\b[0-9a-f]{64}\b', caseSensitive: false),
    (_) => '[hash]',
  );
  // Alamat IPv4, dengan port bila ada (`1.2.3.4:9739`).
  // Nomor versi (`0.21.99`) hanya 3 ruas — tidak ikut.
  out = out.replaceAllMapped(
    RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}(?::\d{1,5})?\b'),
    (_) => '[ip]',
  );
  return out;
}
