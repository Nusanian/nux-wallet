import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Public key operator Tokow (base64, 32 byte) — dimasukkan ke
/// aplikasi sebagai konstanta (rancangan-lisensi-mode-toko.md §3).
///
/// TERPASANG 30 Nov 2026: NUX membuat keypair di PC-nya
/// (`python3 buat_lisensi.py buat-keypair`) dan mengirim HANYA
/// public key-nya; Strider menempelkannya di sini. Private key
/// tidak pernah disentuh Strider, tidak ada di repo/chat.
/// Gerbang kini HIDUP: kode lisensi OTA bisa diverifikasi
/// terhadap node id dompet (offline, tiap buka Tokow).
const storeLicensePublicKeyB64 = 'hxoW83ThOrspWhqbvW3WEbXtL4yS5d7xTh54yIHxYz0=';

/// Kunci SharedPreferences untuk kode lisensi tersimpan.
/// Yang disimpan adalah KODE-nya (bukan boolean): gerbang
/// memverifikasi tanda tangan kode itu terhadap node id dompet
/// setiap kali Tokow dibuka (offline, tanpa boolean mentah).
const _codeKey = 'store_license_code_v1';

/// Domain yang ditandatangani, persis seperti di generator
/// (`buat_lisensi.py`): domain + node id (33 byte mentah).
const _licenseDomain = 'elnux-store-v1';

/// Batas versi gratis Tokow (keputusan NUX 30 Nov 2026 §10):
/// produk/menu maksimal 5 item, maksimal 1 user.
const freeTierMaxProducts = 5;
const freeTierMaxUsers = 1;

/// Aturan batas produk (dipakai layar kelola katalog + tes):
/// tambah produk baru terhalang bila sudah di batas DAN Tokow
/// belum berbayar. Ubah produk yang sudah ada tidak dihitung.
bool catalogAddBlocked({
  required int itemCount,
  required bool isUnlocked,
}) => !isUnlocked && itemCount >= freeTierMaxProducts;

/// Hasil verifikasi satu kode lisensi lawan satu node id.
enum LicenseCheck {
  /// Kode sah untuk dompet ini.
  valid,

  /// Kode tidak bisa dibaca (bukan base32 / panjang salah).
  formatSalah,

  /// Kode bisa dibaca tapi tanda tangannya tidak cocok dengan
  /// dompet ini (kode milik dompet lain, atau dipalsukan).
  tidakCocok,

  /// Public key operator belum terpasang di build ini — tidak
  /// ada kode yang bisa diverifikasi.
  kunciBelumAda,
}

/// Gerbang lisensi Tokow (sekali bayar, 2 jalur — §1 rancangan):
/// lolos bila ada kode lisensi OTA yang sah ATAU pembelian Play
/// yang sah. Jalur Play belum dibangun (menyusul saat rilis Play,
/// §5) — sampai saat itu hanya jalur OTA yang bisa meloloskan.
class StoreLicenseService {
  StoreLicenseService({String? publicKeyB64})
    : _publicKeyB64 = publicKeyB64 ?? storeLicensePublicKeyB64;

  final String _publicKeyB64;

  Uint8List? _publicKeyBytes() {
    if (_publicKeyB64.isEmpty) return null;
    try {
      final bytes = base64Decode(_publicKeyB64);
      if (bytes.length != 32) return null;
      return bytes;
    } on FormatException {
      return null;
    }
  }

  /// Verifikasi satu kode lawan satu node id (66 hex). Tidak
  /// pernah melempar — semua kegagalan jadi [LicenseCheck].
  Future<LicenseCheck> verifyCode(String code, String? nodeIdHex) async {
    final pk = _publicKeyBytes();
    if (pk == null) return LicenseCheck.kunciBelumAda;
    final nodeId = _nodeIdBytes(nodeIdHex);
    if (nodeId == null) return LicenseCheck.tidakCocok;
    final sig = _decodeLicenseCode(code);
    if (sig == null) return LicenseCheck.formatSalah;
    final message = Uint8List.fromList(
      utf8.encode(_licenseDomain) + nodeId,
    );
    try {
      final ok = await Ed25519().verify(
        message,
        signature: Signature(
          sig,
          publicKey: SimplePublicKey(pk, type: KeyPairType.ed25519),
        ),
      );
      return ok ? LicenseCheck.valid : LicenseCheck.tidakCocok;
    } on Exception {
      // Verifikasi kriptografi gagal = kode tidak sah.
      return LicenseCheck.tidakCocok;
    }
  }

  /// True bila dompet ini berhak atas Tokow berbayar: ada kode
  /// tersimpan yang lolos verifikasi atas node id saat ini, ATAU
  /// ada pembelian Play yang sah. Tanpa lisensi Tokow tetap
  /// terbuka dalam batasan versi gratis — nilai ini hanya
  /// membuka batasan itu, bukan pintu masuknya. Node id null
  /// (dompet belum jalan) selalu terkunci.
  Future<bool> isUnlocked(String? nodeIdHex) async {
    if (nodeIdHex == null) return false;
    if (await hasPlayPurchase()) return true;
    final code = await loadCode();
    if (code == null || code.isEmpty) return false;
    return await verifyCode(code, nodeIdHex) == LicenseCheck.valid;
  }

  /// Bukti pembelian Play yang sah. BELUM DIBANGUN (rancangan §5):
  /// selalu false sampai Play Billing diintegrasikan.
  Future<bool> hasPlayPurchase() async => false;

  Future<void> saveCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_codeKey, code.trim());
  }

  Future<String?> loadCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_codeKey);
  }

  /// Node id 66 hex (public key terkompresi, awal 02/03) -> 33 byte.
  /// Null bila formatnya salah.
  static Uint8List? _nodeIdBytes(String? nodeIdHex) {
    if (nodeIdHex == null) return null;
    final s = nodeIdHex.trim().toLowerCase();
    if (s.length != 66) return null;
    try {
      final bytes = Uint8List.fromList(
        List.generate(33, (i) => int.parse(s.substring(i * 2, i * 2 + 2), radix: 16)),
      );
      if (bytes[0] != 0x02 && bytes[0] != 0x03) return null;
      return bytes;
    } on FormatException {
      return null;
    }
  }

  /// Kode lisensi (base32, boleh berisi '-' / spasi / huruf kecil)
  /// -> 64 byte tanda tangan. Null bila format salah.
  static Uint8List? _decodeLicenseCode(String code) {
    final clean = code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    if (clean.isEmpty) return null;
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    var buffer = 0;
    var bits = 0;
    final out = <int>[];
    for (var i = 0; i < clean.length; i++) {
      final value = alphabet.indexOf(clean[i]);
      if (value < 0) return null;
      buffer = (buffer << 5) | value;
      bits += 5;
      if (bits >= 8) {
        bits -= 8;
        out.add((buffer >> bits) & 0xFF);
      }
    }
    if (out.length != 64) return null;
    return Uint8List.fromList(out);
  }
}
