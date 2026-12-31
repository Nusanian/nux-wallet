/// Tautan dalam terima: `elnux://terima?nominal=<nusan>`.
///
/// Dipakai pembuat airdrop/faucet (mis. Nusa Node) supaya penerima
/// tidak mengetik nominal sendiri: aplikasi lain membuka tautan
/// ini, ELNUX membuka layar Terima dengan nominal sudah terisi,
/// penerima tinggal menekan Buat Invoice. ELNUX tidak punya
/// LNURLp, jadi invoice tetap lahir dari HP penerima — tautan ini
/// hanya menghilangkan langkah mengetiknya.
///
/// Parser murni supaya bisa diuji tanpa Android: tautan yang tidak
/// dikenal atau nominal yang tidak sah menghasilkan null dan
/// diabaikan diam-diam (aplikasi membuka seperti biasa).
library;

/// Nominal maksimum yang diterima dari tautan, dalam nusan.
/// Plafon JIT LSP adalah 10.000 NUX = 1.000.000.000.000 nusan;
/// nominal tautan di atas itu pasti salah ketik/penyalahgunaan.
const int deeplinkTerimaMaksNusan = 1000000000000;

/// Ambil nominal nusan dari tautan `elnux://terima?nominal=...`.
///
/// Mengembalikan null bila skema/host bukan milik kita, parameter
/// nominal hilang, bukan bilangan bulat positif, atau melewati
/// [deeplinkTerimaMaksNusan].
int? parseDeeplinkTerimaNominal(String? tautan) {
  if (tautan == null || tautan.isEmpty) return null;
  final uri = Uri.tryParse(tautan);
  if (uri == null) return null;
  if (uri.scheme != 'elnux' || uri.host != 'terima') return null;
  final mentah = uri.queryParameters['nominal'];
  if (mentah == null || mentah.isEmpty) return null;
  // Hanya digit polos: tanpa tanda, spasi, pemisah ribuan, atau
  // desimal — nominal tautan selalu nusan bulat.
  if (!RegExp(r'^[0-9]+$').hasMatch(mentah)) return null;
  final nominal = int.tryParse(mentah);
  if (nominal == null || nominal <= 0) return null;
  if (nominal > deeplinkTerimaMaksNusan) return null;
  return nominal;
}
