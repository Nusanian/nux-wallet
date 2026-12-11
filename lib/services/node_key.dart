import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// Turunan kunci node LDK + tanda tangan ECDSA secp256k1 untuk registrasi
/// push-token (Fase 3).
///
/// RANTAI DERIVASI — sama persis dengan fork ldk-node yang dipakai ELNUX,
/// dibuktikan terhadap kode Rust-nya (bukan asumsi):
/// 1. `builder.rs` (`build_with_store_internal`): seed 64 byte dompet
///    → `Xpriv::new_master(network, seed)` (BIP32 master) → 32 byte
///    `xprv.private_key` dipakai sebagai `ldk_seed_bytes`.
/// 2. `lightning` 0.2.0 `KeysManager::new` (`sign/mod.rs`): `Xpriv::new_master`
///    dari `ldk_seed_bytes` lalu `derive_priv(Hardened 0)` → `node_secret`.
///    (Flag `v2_remote_key_derivation=true` yang dipakai fork hanya
///    memengaruhi kunci channel, bukan kunci node.)
/// 3. `node_id` = pubkey terkompresi dari `node_secret`.
///
/// Pembuktian: program referensi Rust (crate `lightning` 0.2.0 asli,
/// jalur yang sama) untuk seed uji byte 0x00..0x3f memberi
/// `node_id=025475fe…` — lihat `test/push_token_test.dart`, yang
/// menegaskan nilai itu byte-per-byte. Bila rantai ini berubah di
/// fork, test itu yang pertama gagal — jangan "memperbaiki" test
/// tanpa memeriksa ulang kode Rust-nya.
///
/// Kunci TIDAK PERNAH disimpan: turunan ini hanya di memori, dari
/// seed yang sudah dipegang `_bootInner` untuk `lspService.init`.
/// Tidak ada jalur di sini yang membaca berkas seed / secure storage.

/// Orde kurva secp256k1.
final BigInt _secp256k1N = BigInt.parse(
  'fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141',
  radix: 16,
);

final ECDomainParameters _secp256k1 = ECDomainParameters('secp256k1');

String _bytesToHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List _hexToBytes(String hex) {
  final out = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

BigInt _bytesToBigInt(List<int> bytes) =>
    BigInt.parse(_bytesToHex(bytes), radix: 16);

Uint8List _bigIntTo32Bytes(BigInt v) {
  final hex = v.toRadixString(16).padLeft(64, '0');
  return _hexToBytes(hex.substring(hex.length - 64));
}

/// BIP32 master dari [seed]: HMAC-SHA512(kunci "Bitcoin seed").
/// Mengembalikan (kunci privat 32 byte, chain code 32 byte).
({Uint8List priv, Uint8List chainCode}) _bip32Master(List<int> seed) {
  final i = Hmac(
    sha512,
    utf8.encode('Bitcoin seed'),
  ).convert(seed).bytes;
  return (
    priv: Uint8List.fromList(i.sublist(0, 32)),
    chainCode: Uint8List.fromList(i.sublist(32)),
  );
}

/// Turunan hardened BIP32 `m/0'` dari kunci induk ([parentPriv],
/// [parentChainCode]) — persis `Xpriv::derive_priv(Hardened 0)`
/// di rust-bitcoin.
Uint8List _bip32HardenedChild(
  Uint8List parentPriv,
  Uint8List parentChainCode,
) {
  final data = Uint8List(37);
  data[0] = 0;
  data.setRange(1, 33, parentPriv);
  data.buffer.asByteData().setUint32(33, 0x80000000, Endian.big);
  final i = Hmac(sha512, parentChainCode).convert(data).bytes;
  final child = (_bytesToBigInt(parentPriv) + _bytesToBigInt(i.sublist(0, 32))) %
      _secp256k1N;
  if (child == BigInt.zero) {
    throw StateError('Turunan kunci node tidak valid (nol).');
  }
  return _bigIntTo32Bytes(child);
}

/// 32 byte `ldk_seed_bytes` dari seed dompet 64 byte: kunci privat
/// master BIP32 seed itu (langkah 1 rantai di atas).
Uint8List deriveLdkSeed(List<int> seedBytes) {
  if (seedBytes.length != 64) {
    throw ArgumentError('Seed dompet harus 64 byte.');
  }
  return _bip32Master(seedBytes).priv;
}

/// Kunci rahasia node (32 byte) dari seed dompet 64 byte — seluruh
/// rantai langkah 1–2: master seed → `ldk_seed_bytes` → master
/// kedua → hardened 0.
Uint8List deriveNodeSecretKey(List<int> seedBytes) {
  final ldkSeed = deriveLdkSeed(seedBytes);
  final master = _bip32Master(ldkSeed);
  return _bip32HardenedChild(master.priv, master.chainCode);
}

/// Pubkey terkompresi (hex 66 karakter, huruf kecil) dari kunci
/// rahasia 32 byte — inilah `node_id` LDK.
String compressedPublicKeyHex(Uint8List secretKey) {
  if (secretKey.length != 32) {
    throw ArgumentError('Kunci rahasia harus 32 byte.');
  }
  final q = _secp256k1.G * _bytesToBigInt(secretKey);
  return _bytesToHex(q!.getEncoded(true));
}

/// Alias: `node_id` dari kunci rahasia node.
String nodeIdFromSecretKey(Uint8List secretKey) =>
    compressedPublicKeyHex(secretKey);

/// Digest yang ditandatangani saat registrasi push-token — byte
/// yang SAMA PERSIS dengan `push_token_digest` di `sewa_server.py`
/// (Fase 2): SHA256(UTF-8("ELNUX-push-token:" + node_id + ":" +
/// fcm_token)), node_id huruf kecil. Prefix domain WAJIB — tanpa
/// itu tanda tangan tidak akan diterima server.
Uint8List pushTokenDigest({
  required String nodeId,
  required String fcmToken,
}) {
  final msg = 'ELNUX-push-token:${nodeId.toLowerCase()}:$fcmToken';
  return Uint8List.fromList(sha256.convert(utf8.encode(msg)).bytes);
}

/// Tanda tangan ECDSA secp256k1 atas [digest] (32 byte, sudah
/// SHA256) dengan [nodeSecretKey] — 64 byte compact (r||s) hex.
///
/// Deterministik (RFC 6979, `DET-ECDSA` pointycastle): kunci +
/// digest yang sama selalu memberi tanda tangan yang sama, jadi
/// hasilnya bisa diuji byte-per-byte (lihat
/// `test/push_token_test.dart`). Server menerima compact maupun
/// DER — yang dikirim selalu compact.
String signPushTokenDigest({
  required Uint8List nodeSecretKey,
  required Uint8List digest,
}) {
  if (nodeSecretKey.length != 32) {
    throw ArgumentError('Kunci rahasia harus 32 byte.');
  }
  if (digest.length != 32) {
    throw ArgumentError('Digest harus 32 byte (SHA256).');
  }
  final priv = ECPrivateKey(_bytesToBigInt(nodeSecretKey), _secp256k1);
  // Digest null = pesan TIDAK di-hash lagi (sudah SHA256); Mac
  // HMAC-SHA256 = RFC 6979 untuk perhitungan k.
  final signer = ECDSASigner(null, Mac('SHA-256/HMAC'));
  signer.init(true, PrivateKeyParameter<ECPrivateKey>(priv));
  final sig = signer.generateSignature(digest) as ECSignature;
  return _bytesToHex(_bigIntTo32Bytes(sig.r)) +
      _bytesToHex(_bigIntTo32Bytes(sig.s));
}
