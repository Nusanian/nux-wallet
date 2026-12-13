import 'package:bip39/bip39.dart' as bip39;
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/recovery_sweep.dart';

/// Vektor emas lab pemulihan saldo channel (12 Des 2026,
/// recovery-lab/EVIDENCE.md). Derivasi Dart yang meleset satu
/// byte pun wajib gagal di sini, bukan di HP user.
void main() {
  group('vektor emas varian ELNUX (P2WPKH idx 74)', () {
    final seed = bip39.mnemonicToSeed(
      'legal winner thank year wave sausage worth useful legal winner '
      'thank yellow',
    );

    test('kunci + script persis lab', () {
      final key = deriveRecoveryKey(seed, 74);
      expect(
        bytesToHex(key.pubkey),
        '035c6cbfc8f5bda227e0cd12a90770cfa9fde3a44b48bf6cb4a82f565514f4baa9',
      );
      expect(
        bytesToHex(key.p2wpkhScript),
        '001481954e320d244493b7430f973a77aee6f3f3730c',
      );
    });

    test('peta 2000 script menemukan idx 74', () {
      final map = recoveryScriptMap(seed);
      expect(map.length, 2000);
      final hit = map['001481954e320d244493b7430f973a77aee6f3f3730c'];
      expect(hit, isNotNull);
      expect(hit!.key.index, 74);
      expect(hit.kind, RecoveryScriptKind.p2wpkh);
    });

    test('tx sapuan persis lab (txid b306a189…)', () {
      final key = deriveRecoveryKey(seed, 74);
      final sweep = buildSweepTx(
        commitmentTxid:
            'e318d4d84f744cd86449f6bbd838648bf2bdd3852b6b38461623f2b514b6f46f',
        vout: 1,
        valueNusan: 4749276,
        key: key,
        kind: RecoveryScriptKind.p2wpkh,
        destScript: hexToBytes('0014920ca7d6e64bb90cd2a7962354c848d252038583'),
      );
      expect(sweep.netNusan, 4748276);
      expect(
        sweep.txid,
        'b306a1890c612532149ef9f70c6ab9bef211d8bb5c64417ea1c9608a2c3c2e0e',
      );
      final parsed = parseRawTx(sweep.rawHex);
      expect(parsed.txid, sweep.txid);
      expect(parsed.outputs.single.valueNusan, 4748276);
    });
  });

  group('vektor emas varian anchors (P2WSH idx 25)', () {
    final seed = bip39.mnemonicToSeed(
      'abandon abandon abandon abandon abandon abandon abandon abandon '
      'abandon abandon abandon about',
    );

    test('kunci + script persis lab', () {
      final key = deriveRecoveryKey(seed, 25);
      expect(
        bytesToHex(key.pubkey),
        '028a9272e26b68f8749e101fad8acafcdf8d6a62a1a28a2b7e4d7514a132548a61',
      );
      expect(
        bytesToHex(key.p2wshScript),
        '0020704e0c13d5f3b2f9d2eac2e1f0f111cc8e0c2949bd3efa95d081b7a237a42ef6',
      );
    });

    test('tx sapuan persis lab (txid 796a304f…)', () {
      final key = deriveRecoveryKey(seed, 25);
      final sweep = buildSweepTx(
        commitmentTxid:
            'dea03a2e1a5a86aff68ce595acb1f973a9d25b77f7c94720c43e21d9f7a880b3',
        vout: 3,
        valueNusan: 4748778,
        key: key,
        kind: RecoveryScriptKind.p2wshKeyedAnchor,
        destScript: hexToBytes('0014d0c4a3ef09e997b6e99e397e518fe3e41a118ca1'),
      );
      expect(sweep.netNusan, 4747778);
      expect(
        sweep.txid,
        '796a304fd0836852b03d497e2427de2bbefe373967235668d11bb9f19d3eacb3',
      );
    });

    test('kontrol negatif: script LSP tidak cocok', () {
      final map = recoveryScriptMap(seed);
      // to_local LSP + kedua anchor lab tidak boleh cocok.
      expect(
        map.containsKey(
          '002012506a74a1776c186dca0abe8f621f6d8fa3db8fc4462919378825cc1c4d4e10',
        ),
        isFalse,
      );
    });
  });

  group('parse tx + alamat', () {
    test('parse commitment segwit: output + txid', () {
      // Tx sapuan emas varian B sebagai bahan parse.
      final seed = bip39.mnemonicToSeed(
        'legal winner thank year wave sausage worth useful legal winner '
        'thank yellow',
      );
      final sweep = buildSweepTx(
        commitmentTxid:
            'e318d4d84f744cd86449f6bbd838648bf2bdd3852b6b38461623f2b514b6f46f',
        vout: 1,
        valueNusan: 4749276,
        key: deriveRecoveryKey(seed, 74),
        kind: RecoveryScriptKind.p2wpkh,
        destScript: hexToBytes('0014920ca7d6e64bb90cd2a7962354c848d252038583'),
      );
      final parsed = parseRawTx(sweep.rawHex);
      expect(parsed.outputs.length, 1);
      expect(
        parsed.outputs.single.scriptHex,
        '0014920ca7d6e64bb90cd2a7962354c848d252038583',
      );
      expect(() => parseRawTx('zz'), throwsFormatException);
      expect(
        () => parseRawTx(sweep.rawHex.substring(0, 20)),
        throwsFormatException,
      );
    });

    test('decode alamat bech32 v0 + checksum', () {
      // Alamat P2WPKH testnet generik dari script emas dest lab
      // tidak diketahui string-nya; pakai vektor BIP173 bc1qw508…
      final script = scriptFromBech32Address(
        'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
      );
      expect(
        bytesToHex(script),
        '0014751e76e8199196d454941c45d1b3a323f1433bd6',
      );
      expect(
        () => scriptFromBech32Address(
          'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t5',
        ),
        throwsFormatException,
      );
    });

    test('sapuan menolak nilai <= fee', () {
      final seed = bip39.mnemonicToSeed(
        'abandon abandon abandon abandon abandon abandon abandon abandon '
        'abandon abandon abandon about',
      );
      expect(
        () => buildSweepTx(
          commitmentTxid: '00' * 32,
          vout: 0,
          valueNusan: 1000,
          key: deriveRecoveryKey(seed, 0),
          kind: RecoveryScriptKind.p2wpkh,
          destScript: hexToBytes('0014${'11' * 20}'),
        ),
        throwsArgumentError,
      );
    });
  });
}
