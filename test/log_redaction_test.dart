import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/log_redaction.dart';

/// Contoh baris log node (sintetis — node id, hash, alamat, dan
/// invoice di bawah adalah nilai boneka, bukan data pengguna).
/// Invoice-nya dirakit dengan encoder bech32 independen + tag 'n',
/// jadi bentuknya sama seperti invoice ELNUX asli.
const _invoice =
    'lnnu150u1p4sejgqpp5zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zygsnp4qg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zydq9w3jhxuth7sz';

const _sampleLog = '''
2026-12-03 01:31:46.863 INFO  [ldk_node:227] Starting up LDK Node with node ID 034bb60b490473398771e093fc7503cace2865fffa93bf096b59efef51d1bf29c4 on network: nusacoin
2026-12-03 01:26:36.315 INFO  [ldk_node::connection:65] Connecting to peer: 02a3c442a933b1f0a630d56151e84a19f17b662541b2e305a3878b8255c572981a@163.245.193.102:9739
2026-12-03 01:31:46.863 INFO  [ldk_node::payment::bolt11:493] Invoice created: $_invoice
2026-12-01 13:37:57.772 INFO  [ldk_node::payment::onchain:62] Generated new funding address: nu1qrmy7wq0hetxz7adlp4he5plxrq49s6vkr92qrt
2026-12-03 01:27:00.812 INFO  [ldk_node::event:1057] Successfully sent payment of 1000000msat (fee 0 msat) with payment hash 4184dcfdf42e92e4bc895d033359e369aa66a402d2156633738f747d08dcefbb
2026-12-02 14:13:13.878 ERROR [lightning::ln::outbound_payment:1451] Failed to find route for payment with id 07e2f4d2deffdfd5f4f05fed33c75709a4ea185f67638be2f0f21c003c9e8f4b and hash 07e2f4d2deffdfd5f4f05fed33c75709a4ea185f67638be2f0f21c003c9e8f4b
2026-12-02 14:00:15.959 INFO  [ldk_node::chain::electrum:455] Sync of Lightning wallet finished in 441ms.
''';

void main() {
  group('redactNodeLog', () {
    test('pengenal disensor, sisanya utuh', () {
      final out = redactNodeLog(_sampleLog);
      // Tidak ada lagi pengenal mentah.
      expect(out.contains('034bb60b490473398771e093fc7503cace2865fffa93bf096b59efef51d1bf29c4'),
          isFalse);
      expect(out.contains('02a3c442a933b1f0a630d56151e84a19f17b662541b2e305a3878b8255c572981a'),
          isFalse);
      expect(out.contains('163.245.193.102:9739'), isFalse);
      expect(out.contains(_invoice), isFalse);
      expect(out.contains('nu1qrmy7wq0hetxz7adlp4he5plxrq49s6vkr92qrt'),
          isFalse);
      expect(out.contains('4184dcfdf42e92e4bc895d033359e369aa66a402d2156633738f747d08dcefbb'),
          isFalse);
      expect(out.contains('07e2f4d2deffdfd5f4f05fed33c75709a4ea185f67638be2f0f21c003c9e8f4b'),
          isFalse);
      // Token sensornya ada.
      expect(out.contains('[node]'), isTrue);
      expect(out.contains('[ip]'), isTrue);
      expect(out.contains('[invoice]'), isTrue);
      expect(out.contains('[address]'), isTrue);
      expect(out.contains('[hash]'), isTrue);
      // Yang bukan pengenal tetap terbaca: waktu, modul, teks
      // error, dan NOMINAL (diperlukan untuk debug pembayaran).
      expect(out.contains('2026-12-03 01:31:46.863'), isTrue);
      expect(out.contains('[ldk_node::event:1057]'), isTrue);
      expect(out.contains('Successfully sent payment of 1000000msat (fee 0 msat)'),
          isTrue);
      expect(out.contains('Failed to find route for payment'), isTrue);
      expect(out.contains('Sync of Lightning wallet finished in 441ms.'),
          isTrue);
      // Bentuk barisnya utuh: jumlah baris sama.
      expect(out.split('\n').length, _sampleLog.split('\n').length);
    });

    test('baris tanpa pengenal tidak berubah', () {
      const line =
          '2026-12-02 14:00:15.959 INFO  [ldk_node::chain::electrum:455] Sync of Lightning wallet finished in 441ms.';
      expect(redactNodeLog(line), line);
    });

    test('nomor versi tidak dikira alamat IP', () {
      const line = 'ldk_node version 0.21.99 started';
      expect(redactNodeLog(line), line);
    });

    test('jalur modul lightning::ln tidak dikira invoice', () {
      const line =
          'DEBUG [lightning::ln::channel:11100] Not producing channel_ready';
      expect(redactNodeLog(line), line);
    });

    test('masukan kosong → kosong', () {
      expect(redactNodeLog(''), '');
    });
  });
}
