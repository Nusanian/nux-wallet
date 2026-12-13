/// Logika murni Kirim On-chain — validasi alamat tujuan dan
/// perhitungan biaya/kirim-semua, terpisah dari UI supaya bisa
/// diuji unit tanpa node.
///
/// Alamat yang diterima persis yang dikenal jaringan Nusacoin
/// (chainparams): bech32 SegWit v0 `nu1…` (mainnet) / `tn1…`
/// (testnet), dan base58check lama P2PKH/P2SH (prefix mainnet
/// 0x35/0x4b, testnet 111/196). Alamat jaringan lain ditolak DI
/// SINI dengan alasan yang jelas — bukan dibiarkan gagal di node
/// sesudah user mengonfirmasi. SegWit v1 (Taproot) ditolak:
/// belum aktif di Nusacoin, mengirim ke sana berisiko dana
/// bisa diambil siapa pun sebelum aktivasi.
library;

import 'package:crypto/crypto.dart';

/// Hasil validasi alamat tujuan on-chain.
enum OnchainAddressProblem {
  /// Kolom kosong.
  empty,

  /// Alamat sah secara bentuk, tapi milik jaringan lain
  /// (mis. `tn1…` di aplikasi mainnet).
  wrongNetwork,

  /// Bentuk/checksum tidak sah, atau jenis alamat yang tidak
  /// didukung (termasuk SegWit v1/Taproot yang belum aktif).
  invalid,
}

/// Bersihkan teks alamat dari tempelan/pindai QR: buang spasi
/// tepi dan awalan URI BIP21 (`nusacoin:`, `bitcoin:`) beserta
/// parameter `?…` sesudahnya. Isi lain dikembalikan apa adanya
/// untuk dinilai [validateOnchainAddress].
String normalizeOnchainAddress(String raw) {
  var text = raw.trim();
  final lower = text.toLowerCase();
  for (final scheme in const ['nusacoin:', 'bitcoin:']) {
    if (lower.startsWith(scheme)) {
      text = text.substring(scheme.length).trim();
      break;
    }
  }
  final q = text.indexOf('?');
  if (q >= 0) text = text.substring(0, q).trim();
  return text;
}

/// Nilai [raw] sebagai alamat tujuan untuk jaringan aplikasi
/// ini ([isTestnet] dari kulit branch). Null = sah dipakai.
OnchainAddressProblem? validateOnchainAddress(
  String raw, {
  required bool isTestnet,
}) {
  final address = normalizeOnchainAddress(raw);
  if (address.isEmpty) return OnchainAddressProblem.empty;
  final lower = address.toLowerCase();
  if (lower.startsWith('nu1') || lower.startsWith('tn1')) {
    return _validateBech32(address, isTestnet: isTestnet);
  }
  return _validateBase58(address, isTestnet: isTestnet);
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';

OnchainAddressProblem? _validateBech32(
  String address, {
  required bool isTestnet,
}) {
  // Bech32 sah dalam huruf besar semua ATAU kecil semua;
  // campuran keduanya tidak sah.
  if (address != address.toLowerCase() &&
      address != address.toUpperCase()) {
    return OnchainAddressProblem.invalid;
  }
  final s = address.toLowerCase();
  final sep = s.lastIndexOf('1');
  if (sep < 1 || sep + 7 > s.length) {
    return OnchainAddressProblem.invalid;
  }
  final hrp = s.substring(0, sep);
  if (hrp != 'nu' && hrp != 'tn') {
    return OnchainAddressProblem.invalid;
  }
  final data = <int>[];
  for (var i = sep + 1; i < s.length; i++) {
    final v = _bech32Charset.indexOf(s[i]);
    if (v < 0) return OnchainAddressProblem.invalid;
    data.add(v);
  }
  // Checksum bech32 (bukan bech32m): polymod harus 1. SegWit v1
  // memakai bech32m sehingga otomatis tertolak di sini juga.
  if (_bech32Polymod([..._hrpExpand(hrp), ...data]) != 1) {
    return OnchainAddressProblem.invalid;
  }
  final payload = data.sublist(0, data.length - 6);
  if (payload.isEmpty) return OnchainAddressProblem.invalid;
  // Versi witness: hanya v0 yang aktif di Nusacoin.
  if (payload.first != 0) return OnchainAddressProblem.invalid;
  final program = _convertBits(payload.sublist(1), 5, 8, pad: false);
  if (program == null) return OnchainAddressProblem.invalid;
  // Program v0 sah: 20 byte (P2WPKH) atau 32 byte (P2WSH).
  if (program.length != 20 && program.length != 32) {
    return OnchainAddressProblem.invalid;
  }
  final addressIsTestnet = hrp == 'tn';
  if (addressIsTestnet != isTestnet) {
    return OnchainAddressProblem.wrongNetwork;
  }
  return null;
}

List<int> _hrpExpand(String hrp) => [
      for (final c in hrp.codeUnits) c >> 5,
      0,
      for (final c in hrp.codeUnits) c & 31,
    ];

int _bech32Polymod(List<int> values) {
  const generators = [0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3];
  var chk = 1;
  for (final v in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ v;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) != 0) chk ^= generators[i];
    }
  }
  return chk;
}

List<int>? _convertBits(List<int> data, int from, int to,
    {required bool pad}) {
  var acc = 0;
  var bits = 0;
  final result = <int>[];
  final maxv = (1 << to) - 1;
  for (final value in data) {
    if (value < 0 || value >> from != 0) return null;
    acc = (acc << from) | value;
    bits += from;
    while (bits >= to) {
      bits -= to;
      result.add((acc >> bits) & maxv);
    }
  }
  if (pad) {
    if (bits > 0) result.add((acc << (to - bits)) & maxv);
  } else if (bits >= from || ((acc << (to - bits)) & maxv) != 0) {
    return null;
  }
  return result;
}

const _base58Alphabet =
    '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

OnchainAddressProblem? _validateBase58(
  String address, {
  required bool isTestnet,
}) {
  // Decode base58: nol di depan = byte 0x00 di depan.
  var leadingZeros = 0;
  while (leadingZeros < address.length &&
      address[leadingZeros] == '1') {
    leadingZeros++;
  }
  var value = BigInt.zero;
  for (var i = 0; i < address.length; i++) {
    final digit = _base58Alphabet.indexOf(address[i]);
    if (digit < 0) return OnchainAddressProblem.invalid;
    value = value * BigInt.from(58) + BigInt.from(digit);
  }
  final bytes = <int>[];
  while (value > BigInt.zero) {
    bytes.insert(0, (value & BigInt.from(0xff)).toInt());
    value = value >> 8;
  }
  final decoded = [...List.filled(leadingZeros, 0), ...bytes];
  // Base58check alamat: 1 byte versi + 20 byte hash + 4 checksum.
  if (decoded.length != 25) return OnchainAddressProblem.invalid;
  final payload = decoded.sublist(0, 21);
  final checksum = decoded.sublist(21);
  final digest = sha256.convert(sha256.convert(payload).bytes).bytes;
  for (var i = 0; i < 4; i++) {
    if (checksum[i] != digest[i]) {
      return OnchainAddressProblem.invalid;
    }
  }
  final version = payload.first;
  const mainnetVersions = {0x35, 0x4b};
  const testnetVersions = {111, 196};
  if (mainnetVersions.contains(version)) {
    return isTestnet ? OnchainAddressProblem.wrongNetwork : null;
  }
  if (testnetVersions.contains(version)) {
    return isTestnet ? null : OnchainAddressProblem.wrongNetwork;
  }
  return OnchainAddressProblem.invalid;
}

/// Asumsi ukuran transaksi kirim on-chain dalam vB — kirim
/// 1-masukan tipikal ±141 vB; 250 vB memberi ruang masukan
/// tambahan, sama seperti asumsi pendanaan channel
/// (`assumedFundingTxVsizeVb`). Perkiraan biaya memakai angka
/// ini dan DILABELI perkiraan di UI; biaya pasti ditentukan
/// node saat transaksi dirakit.
const int assumedSendTxVsizeVb = 250;

/// Tarif minimum jaringan (nusan/vB) — cadangan TERBUKA bila
/// perkiraan tarif electrs tidak tersedia: UI menampilkannya
/// sebagai tarif minimum, bukan menyembunyikannya. Mengirim
/// dengan tarif eksplisit juga melewati estimator internal
/// node, yang di testnet bisa gagal total.
const double fallbackFeeRateSatPerVb = 1.0;

/// Batas debu (nusan): kiriman di bawah ini ditolak node/
/// jaringan sebagai dust untuk semua jenis alamat.
final BigInt onchainDustLimitSats = BigInt.from(546);

/// Ubah tarif nusan/vB menjadi nusan/kwu untuk binding
/// (`feeRateSatPerKwu`): 1 kwu = 250 vB. Dibulatkan ke atas,
/// minimum 250 (1 nusan/vB) supaya tidak pernah di bawah
/// tarif relay minimum.
BigInt feeRateSatPerKwu(double rateSatPerVb) {
  final kwu = (rateSatPerVb * 250).ceil();
  return BigInt.from(kwu < 250 ? 250 : kwu);
}

/// Perkiraan biaya kirim (nusan utuh) pada [rateSatPerVb]:
/// tarif × [assumedSendTxVsizeVb], dibulatkan ke atas.
BigInt estimateSendFeeSats(double rateSatPerVb) {
  return BigInt.from((rateSatPerVb * assumedSendTxVsizeVb).ceil());
}

/// Perkiraan yang diterima tujuan pada kirim-semua: saldo
/// spendable dikurangi perkiraan biaya. Tidak pernah negatif —
/// saldo yang tidak menutup biaya menghasilkan nol, dan UI
/// menolak kirimnya sebelum konfirmasi.
BigInt estimateSendAllReceivedSats({
  required BigInt spendableSats,
  required BigInt estimatedFeeSats,
}) {
  final received = spendableSats - estimatedFeeSats;
  return received < BigInt.zero ? BigInt.zero : received;
}

/// Apakah kiriman nominal persis [amountSats] muat di saldo
/// spendable SESUDAH menyisakan perkiraan biaya.
bool exactAmountFits({
  required BigInt amountSats,
  required BigInt spendableSats,
  required BigInt estimatedFeeSats,
}) {
  return amountSats + estimatedFeeSats <= spendableSats;
}

/// Teks alamat untuk dialog konfirmasi tidak dipotong — alamat
/// tujuan adalah hal terpenting yang harus bisa diperiksa user
/// huruf demi huruf sebelum dana bergerak.
String onchainAddressForConfirm(String raw) =>
    normalizeOnchainAddress(raw);

/// Sidik pendek alamat untuk pesan sukses (awal…akhir).
String shortOnchainAddress(String raw) {
  final address = normalizeOnchainAddress(raw);
  if (address.length <= 20) return address;
  return '${address.substring(0, 10)}…${address.substring(address.length - 6)}';
}
