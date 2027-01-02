import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/deeplink_terima.dart';

void main() {
  group('parseDeeplinkTerimaNominal', () {
    test('tautan airdrop 0,01 NUX terbaca 1.000.000 nusan', () {
      expect(
        parseDeeplinkTerimaNominal('elnux://terima?nominal=1000000'),
        1000000,
      );
    });

    test('nominal kecil dan plafon JIT diterima', () {
      expect(parseDeeplinkTerimaNominal('elnux://terima?nominal=1'), 1);
      expect(
        parseDeeplinkTerimaNominal(
            'elnux://terima?nominal=$deeplinkTerimaMaksNusan'),
        deeplinkTerimaMaksNusan,
      );
    });

    test('di atas plafon ditolak', () {
      expect(
        parseDeeplinkTerimaNominal(
            'elnux://terima?nominal=${deeplinkTerimaMaksNusan + 1}'),
        isNull,
      );
    });

    test('skema/host lain diabaikan', () {
      expect(parseDeeplinkTerimaNominal('https://terima?nominal=100'), isNull);
      expect(parseDeeplinkTerimaNominal('elnux://kirim?nominal=100'), isNull);
      expect(parseDeeplinkTerimaNominal('lightning:lnnu1abc'), isNull);
    });

    test('nominal tidak sah diabaikan', () {
      for (final tautan in [
        'elnux://terima',
        'elnux://terima?nominal=',
        'elnux://terima?nominal=0',
        'elnux://terima?nominal=-5',
        'elnux://terima?nominal=1.5',
        'elnux://terima?nominal=1.000.000',
        'elnux://terima?nominal=abc',
        'elnux://terima?nominal= 100',
        '',
      ]) {
        expect(parseDeeplinkTerimaNominal(tautan), isNull, reason: tautan);
      }
      expect(parseDeeplinkTerimaNominal(null), isNull);
    });
  });
}
