import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/store_license.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Fixture LAB SAJA — keypair sekali pakai dibuat 30 Nov 2026 di
// /tmp (`buat_lisensi.py buat-keypair`), kunci privatnya dibuang
// sesudah generate; kode dibuat untuk node id di bawah. BUKAN
// kunci produksi — kunci produksi dibuat NUX di PC-nya dan
// public key-nya ditempel ke `storeLicensePublicKeyB64`.
const _labPubKeyB64 = 'j6o+Y/FSdE6cH9uW88ptedthxNtQLoJEzNs+08+32rE=';
const _nodeId =
    '021111111111111111111111111111111111111111111111111111111111111111';
const _otherNodeId =
    '032222222222222222222222222222222222222222222222222222222222222222';
const _code =
    'QIMBL-MWLRK-73UK2-KZDC2-64LPH-C6PTT-JTWL6-URUDB-7OZMZ-YHZFD-IR55H-KVOHF-BMPHQ-WJPIQ-OCPOO-4SIYT-R655J-P7FAZ-5575Q-TBF2H-6CA';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('kunci operator terpasang (konstanta, 30 Nov 2026)', () {
    test('konstanta public key = 32 byte dan gerbang tidak lagi '
        'kunciBelumAda', () async {
      // Kunci produksi NUX (ditempel dari PC-nya). Kode lab dibuat
      // dengan kunci lain, jadi lawan kunci ini hasilnya
      // tidakCocok — yang penting BUKAN kunciBelumAda: itu
      // membuktikan kunci terurai 32 byte dan gerbang hidup.
      // (Bukti penuh butuh kode yang NUX tandatangani dengan
      // private key-nya — diuji lapangan sesudah penjualan
      // pertama, bukan di sini.)
      expect(base64Decode(storeLicensePublicKeyB64).length, 32);
      final service = StoreLicenseService();
      expect(
        await service.verifyCode(_code, _nodeId),
        LicenseCheck.tidakCocok,
      );
    });
  });

  group('StoreLicenseService.verifyCode (Ed25519, kunci lab)', () {
    final service = StoreLicenseService(publicKeyB64: _labPubKeyB64);

    test('kode sah untuk dompet ini -> valid', () async {
      expect(
        await service.verifyCode(_code, _nodeId),
        LicenseCheck.valid,
      );
    });

    test('kode sah tapi dompet lain -> tidakCocok', () async {
      expect(
        await service.verifyCode(_code, _otherNodeId),
        LicenseCheck.tidakCocok,
      );
    });

    test('kode dirusak satu huruf -> tidakCocok', () async {
      // Huruf PERTAMA Q -> R: bit payload di byte tanda tangan
      // pertama berubah, tanda tangan tidak lagi cocok. (Huruf
      // TERAKHIR tidak bisa dipakai untuk ini: 3 bit akhirnya
      // adalah padding base32, mengubahnya tidak mengubah
      // tanda tangan sama sekali.)
      final rusak = 'R${_code.substring(1)}';
      expect(
        await service.verifyCode(rusak, _nodeId),
        LicenseCheck.tidakCocok,
      );
    });

    test('kode bukan base32 / panjang salah -> formatSalah', () async {
      expect(
        await service.verifyCode('bukan-kode', _nodeId),
        LicenseCheck.formatSalah,
      );
      expect(
        await service.verifyCode('', _nodeId),
        LicenseCheck.formatSalah,
      );
    });

    test('kode dengan spasi & huruf kecil tetap dibaca', () async {
      final berantakan = _code.toLowerCase().replaceAll('-', ' ');
      expect(
        await service.verifyCode(berantakan, _nodeId),
        LicenseCheck.valid,
      );
    });

    test('node id salah format -> tidakCocok', () async {
      expect(
        await service.verifyCode(_code, 'xyz'),
        LicenseCheck.tidakCocok,
      );
      expect(
        await service.verifyCode(_code, null),
        LicenseCheck.tidakCocok,
      );
    });

    test('public key kosong -> kunciBelumAda (fail-closed)', () async {
      final tanpaKunci = StoreLicenseService(publicKeyB64: '');
      expect(
        await tanpaKunci.verifyCode(_code, _nodeId),
        LicenseCheck.kunciBelumAda,
      );
      expect(await tanpaKunci.isUnlocked(_nodeId), isFalse);
    });
  });

  group('StoreLicenseService.isUnlocked', () {
    test('tanpa kode tersimpan -> terkunci', () async {
      final service = StoreLicenseService(publicKeyB64: _labPubKeyB64);
      expect(await service.isUnlocked(_nodeId), isFalse);
    });

    test('kode sah tersimpan -> terbuka; dompet lain -> terkunci', () async {
      final service = StoreLicenseService(publicKeyB64: _labPubKeyB64);
      await service.saveCode(_code);
      expect(await service.loadCode(), _code);
      expect(await service.isUnlocked(_nodeId), isTrue);
      expect(await service.isUnlocked(_otherNodeId), isFalse);
      expect(await service.isUnlocked(null), isFalse);
    });
  });

  group('catalogAddBlocked (aturan batas 5 produk)', () {
    test('di batas & gratis -> terhalang; di bawah batas bebas', () {
      expect(
        catalogAddBlocked(itemCount: 5, isUnlocked: false),
        isTrue,
      );
      expect(
        catalogAddBlocked(itemCount: 4, isUnlocked: false),
        isFalse,
      );
      expect(
        catalogAddBlocked(itemCount: 0, isUnlocked: false),
        isFalse,
      );
    });

    test('berbayar -> tidak pernah terhalang', () {
      expect(
        catalogAddBlocked(itemCount: 5, isUnlocked: true),
        isFalse,
      );
      expect(
        catalogAddBlocked(itemCount: 99, isUnlocked: true),
        isFalse,
      );
    });
  });
}
