import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

import 'node_key.dart';

/// Derivasi kunci + konstruksi tx sapuan pemulihan saldo channel
/// (rancangan pemulihan channel §4.3, bukti lab 12 Des 2026).
///
/// RANTAI DERIVASI — persis ELNUX + fork ldk-node + lightning
/// 0.2.0, dibuktikan alat sapu lab (`recovery-lab/sweep_tool.rs`):
/// frasa → BIP39 seed 64 byte → BIP32 master(seed).private_key
/// = `ldk_seed` → KeysManager v2: master(ldk_seed) derive
/// hardened 8 (static payment key) → hardened idx 0–999.
/// Tiap kunci menghasilkan dua script kandidat output
/// `to_remote` commitment LSP:
/// - P2WPKH static_remote_key (ELNUX produksi, anchors None);
/// - P2WSH keyed-anchor (redeem `<pubkey> OP_CHECKSIGVERIFY
///   OP_1 OP_CSV`, sequence sapuan wajib 1).
///
/// Vektor emas lab (idx 74 P2WPKH, idx 25 P2WSH) ditegaskan
/// byte-per-byte di `test/recovery_sweep_test.dart`. Frasa/seed
/// tidak pernah meninggalkan HP: yang keluar hanya tx bertanda
/// tangan. Sapuan hanya menandatangani output yang script-nya
/// cocok turunan seed sendiri — data server yang salah tidak
/// bisa mengalihkan dana.

/// Fee sapuan tetap (nusan), ditampilkan sebelum konfirmasi.
const int recoverySweepFeeNusan = 1000;

/// Saldo output minimum supaya sapuan ekonomis: fee + debu.
/// Di bawah ini layar menyatakan tidak ekonomis, tidak menyapu.
const int recoveryMinSweepNusan = recoverySweepFeeNusan + 330;

final BigInt _secp256k1N = BigInt.parse(
  'fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141',
  radix: 16,
);
final ECDomainParameters _secp256k1 = ECDomainParameters('secp256k1');

String bytesToHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List hexToBytes(String hex) {
  final clean = hex.trim().toLowerCase();
  if (clean.length.isOdd || !RegExp(r'^[0-9a-f]*$').hasMatch(clean)) {
    throw const FormatException('hex tidak valid');
  }
  final out = Uint8List(clean.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return out;
}

BigInt _bytesToBigInt(List<int> bytes) =>
    bytes.isEmpty ? BigInt.zero : BigInt.parse(bytesToHex(bytes), radix: 16);

Uint8List _bigIntTo32Bytes(BigInt v) {
  final hex = v.toRadixString(16).padLeft(64, '0');
  return hexToBytes(hex.substring(hex.length - 64));
}

Uint8List _sha256(List<int> data) =>
    Uint8List.fromList(sha256.convert(data).bytes);

Uint8List _hash160(List<int> data) {
  final digest = RIPEMD160Digest();
  return digest.process(_sha256(data));
}

/// BIP32 master: (priv, chainCode).
({Uint8List priv, Uint8List chainCode}) _bip32Master(List<int> seed) {
  final i = Hmac(sha512, utf8.encode('Bitcoin seed')).convert(seed).bytes;
  return (
    priv: Uint8List.fromList(i.sublist(0, 32)),
    chainCode: Uint8List.fromList(i.sublist(32)),
  );
}

/// Turunan hardened BIP32 index [index] dari kunci induk.
({Uint8List priv, Uint8List chainCode}) _bip32Hardened(
  Uint8List parentPriv,
  Uint8List parentChainCode,
  int index,
) {
  final data = Uint8List(37);
  data[0] = 0;
  data.setRange(1, 33, parentPriv);
  data.buffer.asByteData().setUint32(33, 0x80000000 + index, Endian.big);
  final i = Hmac(sha512, parentChainCode).convert(data).bytes;
  final child =
      (_bytesToBigInt(parentPriv) + _bytesToBigInt(i.sublist(0, 32))) %
      _secp256k1N;
  if (child == BigInt.zero) {
    throw StateError('Turunan kunci sapuan tidak valid (nol).');
  }
  return (
    priv: _bigIntTo32Bytes(child),
    chainCode: Uint8List.fromList(i.sublist(32)),
  );
}

Uint8List _pubkeyCompressed(Uint8List secretKey) {
  final q = _secp256k1.G * _bytesToBigInt(secretKey);
  return Uint8List.fromList(q!.getEncoded(true));
}

/// Jenis script kandidat output `to_remote`.
enum RecoveryScriptKind { p2wpkh, p2wshKeyedAnchor }

/// Satu kunci sapuan turunan seed + kedua script kandidatnya.
class RecoveryKey {
  final int index;
  final Uint8List secretKey;
  final Uint8List pubkey;
  const RecoveryKey({
    required this.index,
    required this.secretKey,
    required this.pubkey,
  });

  Uint8List get p2wpkhScript {
    final out = Uint8List(22);
    out[0] = 0x00;
    out[1] = 0x14;
    out.setRange(2, 22, _hash160(pubkey));
    return out;
  }

  /// Redeem keyed-anchor: `<pubkey> OP_CHECKSIGVERIFY OP_1 OP_CSV`.
  Uint8List get keyedAnchorRedeem {
    final out = BytesBuilder()
      ..addByte(0x21)
      ..add(pubkey)
      ..addByte(0xad) // OP_CHECKSIGVERIFY
      ..addByte(0x51) // OP_1
      ..addByte(0xb2); // OP_CSV
    return out.toBytes();
  }

  Uint8List get p2wshScript {
    final out = Uint8List(34);
    out[0] = 0x00;
    out[1] = 0x20;
    out.setRange(2, 34, _sha256(keyedAnchorRedeem));
    return out;
  }

  Uint8List scriptFor(RecoveryScriptKind kind) =>
      kind == RecoveryScriptKind.p2wpkh ? p2wpkhScript : p2wshScript;
}

/// Turunkan kunci sapuan idx [index] dari seed dompet 64 byte.
RecoveryKey deriveRecoveryKey(List<int> seedBytes, int index) {
  if (index < 0 || index > 999) {
    throw ArgumentError('Indeks kunci sapuan harus 0–999.');
  }
  final ldkSeed = deriveLdkSeed(seedBytes);
  final master = _bip32Master(ldkSeed);
  final staticKey = _bip32Hardened(master.priv, master.chainCode, 8);
  final key = _bip32Hardened(staticKey.priv, staticKey.chainCode, index);
  return RecoveryKey(
    index: index,
    secretKey: key.priv,
    pubkey: _pubkeyCompressed(key.priv),
  );
}

/// Peta scriptHex → (kunci, jenis) untuk 2.000 script kandidat.
/// Dihitung sekali per pemeriksaan; 1.000 turunan BIP32 + pubkey
/// cukup ringan di HP dan jauh lebih aman daripada percaya
/// outpoint dari server.
Map<String, ({RecoveryKey key, RecoveryScriptKind kind})> recoveryScriptMap(
  List<int> seedBytes,
) {
  final ldkSeed = deriveLdkSeed(seedBytes);
  final master = _bip32Master(ldkSeed);
  final staticKey = _bip32Hardened(master.priv, master.chainCode, 8);
  final map = <String, ({RecoveryKey key, RecoveryScriptKind kind})>{};
  for (var idx = 0; idx < 1000; idx++) {
    final derived = _bip32Hardened(staticKey.priv, staticKey.chainCode, idx);
    final key = RecoveryKey(
      index: idx,
      secretKey: derived.priv,
      pubkey: _pubkeyCompressed(derived.priv),
    );
    map[bytesToHex(key.p2wpkhScript)] = (
      key: key,
      kind: RecoveryScriptKind.p2wpkh,
    );
    map[bytesToHex(key.p2wshScript)] = (
      key: key,
      kind: RecoveryScriptKind.p2wshKeyedAnchor,
    );
  }
  return map;
}

/// Output tx hasil parse.
class ParsedTxOutput {
  final int vout;
  final int valueNusan;
  final Uint8List script;
  const ParsedTxOutput({
    required this.vout,
    required this.valueNusan,
    required this.script,
  });
  String get scriptHex => bytesToHex(script);
}

/// Tx hasil parse (segwit maupun legacy) — cukup untuk menemukan
/// output `to_remote` commitment dan memverifikasi txid-nya.
class ParsedTx {
  final String txid;
  final List<ParsedTxOutput> outputs;
  const ParsedTx({required this.txid, required this.outputs});
}

class _Reader {
  final Uint8List _b;
  int _pos = 0;
  _Reader(this._b);
  int get pos => _pos;
  int readByte() {
    if (_pos >= _b.length) throw const FormatException('tx terpotong');
    return _b[_pos++];
  }

  Uint8List readBytes(int n) {
    if (_pos + n > _b.length) throw const FormatException('tx terpotong');
    final out = Uint8List.fromList(_b.sublist(_pos, _pos + n));
    _pos += n;
    return out;
  }

  int readUint32LE() {
    final b = readBytes(4);
    return b[0] | (b[1] << 8) | (b[2] << 16) | (b[3] << 24);
  }

  int readUint64LE() {
    final b = readBytes(8);
    var v = 0;
    for (var i = 7; i >= 0; i--) {
      v = (v << 8) | b[i];
    }
    return v;
  }

  int readVarInt() {
    final first = readByte();
    if (first < 0xfd) return first;
    if (first == 0xfd) {
      final b = readBytes(2);
      return b[0] | (b[1] << 8);
    }
    if (first == 0xfe) return readUint32LE();
    return readUint64LE();
  }

  Uint8List readVarBytes() => readBytes(readVarInt());
}

/// Parse tx mentah hex; txid dihitung dari serialisasi
/// non-witness (double SHA256 terbalik).
ParsedTx parseRawTx(String txHex) {
  final raw = hexToBytes(txHex);
  final r = _Reader(raw);
  final version = r.readBytes(4);
  var segwit = false;
  // Marker 0x00 + flag 0x01 sesudah version = segwit.
  final save = r.pos;
  final marker = r.readByte();
  if (marker == 0x00) {
    final flag = r.readByte();
    if (flag == 0x01) {
      segwit = true;
    } else {
      throw const FormatException('flag segwit tidak dikenal');
    }
  } else {
    r._pos = save;
  }
  final inputCount = r.readVarInt();
  final inputsRaw = BytesBuilder();
  for (var i = 0; i < inputCount; i++) {
    final start = r.pos;
    r.readBytes(32); // prev txid
    r.readBytes(4); // vout
    r.readVarBytes(); // scriptSig
    r.readBytes(4); // sequence
    inputsRaw.add(raw.sublist(start, r.pos));
  }
  final outputCount = r.readVarInt();
  final outputs = <ParsedTxOutput>[];
  final outputsRaw = BytesBuilder();
  for (var i = 0; i < outputCount; i++) {
    final start = r.pos;
    final value = r.readUint64LE();
    final script = r.readVarBytes();
    outputs.add(ParsedTxOutput(vout: i, valueNusan: value, script: script));
    outputsRaw.add(raw.sublist(start, r.pos));
  }
  if (segwit) {
    for (var i = 0; i < inputCount; i++) {
      final items = r.readVarInt();
      for (var j = 0; j < items; j++) {
        r.readVarBytes();
      }
    }
  }
  final lockTime = r.readBytes(4);
  if (r.pos != raw.length) {
    throw const FormatException('sisa byte sesudah tx');
  }
  final stripped = BytesBuilder()
    ..add(version)
    ..add(_varIntBytes(inputCount))
    ..add(inputsRaw.toBytes())
    ..add(_varIntBytes(outputCount))
    ..add(outputsRaw.toBytes())
    ..add(lockTime);
  final digest = _sha256(_sha256(stripped.toBytes()));
  final txid = bytesToHex(digest.reversed.toList());
  return ParsedTx(txid: txid, outputs: outputs);
}

Uint8List _varIntBytes(int v) {
  if (v < 0xfd) return Uint8List.fromList([v]);
  if (v <= 0xffff) {
    return Uint8List.fromList([0xfd, v & 0xff, (v >> 8) & 0xff]);
  }
  final out = Uint8List(5);
  out[0] = 0xfe;
  out.buffer.asByteData().setUint32(1, v, Endian.little);
  return out;
}

Uint8List _uint32LE(int v) {
  final out = Uint8List(4);
  out.buffer.asByteData().setUint32(0, v, Endian.little);
  return out;
}

Uint8List _uint64LE(int v) {
  final out = Uint8List(8);
  out.buffer.asByteData().setUint64(0, v, Endian.little);
  return out;
}

/// Decode alamat bech32 witness v0 (nu1…/tn1…) jadi scriptPubKey.
/// Hanya v0 20/32 byte — alamat tujuan sapuan dari node sendiri.
Uint8List scriptFromBech32Address(String address) {
  const charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
  final addr = address.trim().toLowerCase();
  final sep = addr.lastIndexOf('1');
  if (sep < 1) throw const FormatException('alamat bech32 tidak valid');
  final dataPart = addr.substring(sep + 1);
  if (dataPart.length < 6) {
    throw const FormatException('alamat bech32 tidak valid');
  }
  final values = <int>[];
  for (final ch in dataPart.split('')) {
    final v = charset.indexOf(ch);
    if (v < 0) throw const FormatException('alamat bech32 tidak valid');
    values.add(v);
  }
  // Verifikasi checksum BIP173.
  final hrp = addr.substring(0, sep);
  final polymod = _bech32Polymod([
    ...hrp.codeUnits.map((c) => c >> 5),
    0,
    ...hrp.codeUnits.map((c) => c & 31),
    ...values,
  ]);
  if (polymod != 1) {
    throw const FormatException('checksum alamat tidak valid');
  }
  final payload = values.sublist(0, values.length - 6);
  if (payload.isEmpty || payload[0] != 0) {
    throw const FormatException('hanya alamat witness v0 yang didukung');
  }
  final program = _convertBits(payload.sublist(1), 5, 8, false);
  if (program.length != 20 && program.length != 32) {
    throw const FormatException('panjang program witness tidak valid');
  }
  final out = Uint8List(2 + program.length);
  out[0] = 0x00;
  out[1] = program.length;
  out.setRange(2, out.length, program);
  return out;
}

int _bech32Polymod(List<int> values) {
  const gen = [0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3];
  var chk = 1;
  for (final v in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ v;
    for (var i = 0; i < 5; i++) {
      if (((top >> i) & 1) == 1) chk ^= gen[i];
    }
  }
  return chk;
}

List<int> _convertBits(List<int> data, int from, int to, bool pad) {
  var acc = 0;
  var bits = 0;
  final out = <int>[];
  final maxv = (1 << to) - 1;
  for (final value in data) {
    acc = (acc << from) | value;
    bits += from;
    while (bits >= to) {
      bits -= to;
      out.add((acc >> bits) & maxv);
    }
  }
  if (!pad && bits >= from) {
    throw const FormatException('padding bech32 tidak valid');
  }
  return out;
}

/// Hasil bangun + tanda tangan tx sapuan.
class SweepTx {
  final String txid;
  final String rawHex;
  final int valueNusan;
  final int feeNusan;
  const SweepTx({
    required this.txid,
    required this.rawHex,
    required this.valueNusan,
    required this.feeNusan,
  });
  int get netNusan => valueNusan - feeNusan;
}

/// Bangun + tanda tangani sapuan satu output `to_remote` ke
/// [destScript]. Pemanggil WAJIB sudah memverifikasi script
/// output cocok [key] (peta [recoveryScriptMap]).
SweepTx buildSweepTx({
  required String commitmentTxid,
  required int vout,
  required int valueNusan,
  required RecoveryKey key,
  required RecoveryScriptKind kind,
  required Uint8List destScript,
  int feeNusan = recoverySweepFeeNusan,
}) {
  if (valueNusan <= feeNusan) {
    throw ArgumentError('Nilai output harus melebihi fee sapuan.');
  }
  final isP2wsh = kind == RecoveryScriptKind.p2wshKeyedAnchor;
  final sequence = isP2wsh ? 1 : 0xfffffffd;
  final prevTxidBytes = Uint8List.fromList(
    hexToBytes(commitmentTxid).reversed.toList(),
  );
  final outpoint = BytesBuilder()
    ..add(prevTxidBytes)
    ..add(_uint32LE(vout));
  final output = BytesBuilder()
    ..add(_uint64LE(valueNusan - feeNusan))
    ..add(_varIntBytes(destScript.length))
    ..add(destScript);

  // Sighash BIP143.
  final hashPrevouts = _sha256(_sha256(outpoint.toBytes()));
  final hashSequence = _sha256(_sha256(_uint32LE(sequence)));
  final hashOutputs = _sha256(_sha256(output.toBytes()));
  final scriptCode = isP2wsh
      ? (BytesBuilder()
              ..add(_varIntBytes(key.keyedAnchorRedeem.length))
              ..add(key.keyedAnchorRedeem))
            .toBytes()
      : (BytesBuilder()
              ..addByte(0x19)
              ..addByte(0x76)
              ..addByte(0xa9)
              ..addByte(0x14)
              ..add(_hash160(key.pubkey))
              ..addByte(0x88)
              ..addByte(0xac))
            .toBytes();
  final preimage = BytesBuilder()
    ..add(_uint32LE(2)) // version
    ..add(hashPrevouts)
    ..add(hashSequence)
    ..add(outpoint.toBytes())
    ..add(scriptCode)
    ..add(_uint64LE(valueNusan))
    ..add(_uint32LE(sequence))
    ..add(hashOutputs)
    ..add(_uint32LE(0)) // locktime
    ..add(_uint32LE(1)); // SIGHASH_ALL
  final sighash = _sha256(_sha256(preimage.toBytes()));

  final signature = _signDigestLowS(key.secretKey, sighash);
  final witnessSig = Uint8List.fromList([...signature, 0x01]);

  final tx = BytesBuilder()
    ..add(_uint32LE(2))
    ..addByte(0x00) // segwit marker
    ..addByte(0x01) // segwit flag
    ..addByte(0x01) // 1 input
    ..add(outpoint.toBytes())
    ..addByte(0x00) // scriptSig kosong
    ..add(_uint32LE(sequence))
    ..addByte(0x01) // 1 output
    ..add(output.toBytes())
    ..addByte(0x02) // 2 witness item
    ..add(_varIntBytes(witnessSig.length))
    ..add(witnessSig);
  if (isP2wsh) {
    tx
      ..add(_varIntBytes(key.keyedAnchorRedeem.length))
      ..add(key.keyedAnchorRedeem);
  } else {
    tx
      ..add(_varIntBytes(key.pubkey.length))
      ..add(key.pubkey);
  }
  tx.add(_uint32LE(0));

  final raw = tx.toBytes();
  final parsed = parseRawTx(bytesToHex(raw));
  return SweepTx(
    txid: parsed.txid,
    rawHex: bytesToHex(raw),
    valueNusan: valueNusan,
    feeNusan: feeNusan,
  );
}

/// ECDSA deterministik RFC 6979 atas [digest], DER, low-s —
/// sama dengan `secp.sign_ecdsa` alat lab.
Uint8List _signDigestLowS(Uint8List secretKey, Uint8List digest) {
  final priv = ECPrivateKey(_bytesToBigInt(secretKey), _secp256k1);
  final signer = ECDSASigner(null, Mac('SHA-256/HMAC'));
  signer.init(true, PrivateKeyParameter<ECPrivateKey>(priv));
  final sig = signer.generateSignature(digest) as ECSignature;
  var s = sig.s;
  final halfN = _secp256k1N ~/ BigInt.two;
  if (s > halfN) s = _secp256k1N - s;
  return _derEncode(sig.r, s);
}

Uint8List _derEncode(BigInt r, BigInt s) {
  Uint8List intBytes(BigInt v) {
    var hex = v.toRadixString(16);
    if (hex.length.isOdd) hex = '0$hex';
    var bytes = hexToBytes(hex);
    if (bytes[0] & 0x80 != 0) {
      bytes = Uint8List.fromList([0, ...bytes]);
    }
    return Uint8List.fromList([0x02, bytes.length, ...bytes]);
  }

  final body = BytesBuilder()
    ..add(intBytes(r))
    ..add(intBytes(s));
  final bodyBytes = body.toBytes();
  return Uint8List.fromList([0x30, bodyBytes.length, ...bodyBytes]);
}
