import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/lnurl_pay.dart';

void main() {
  group('isLnurlPayInput', () {
    test('lnurl bech32 dan lightning address dikenali', () {
      expect(
        isLnurlPayInput(
          'LNURL1DP68GURN8GHJ7MRWDE6JUARPDA3X7APWDAEXWTMVDE6HYMRS9A5RW7RDF4AQ3UQ70S',
        ),
        isTrue,
      );
      expect(isLnurlPayInput('murid@sekolah.example'), isTrue);
      expect(isLnurlPayInput('lightning:lnurl1dp68gurn8ghj7mrw'), isTrue);
    });

    test('invoice dan offer bukan LNURL-pay', () {
      expect(isLnurlPayInput('lnnu2510n1p4nj3tvpp588'), isFalse);
      expect(isLnurlPayInput('lno1qgsqvgnwgcg35z6ee2h3yc'), isFalse);
      expect(isLnurlPayInput('bukan apa-apa'), isFalse);
    });
  });

  group('decodeLnurlBech32', () {
    test('QR statis NuKids ter-decode ke URL lnurlp', () {
      // QR statis lapangan 31 Des 2026 (h7xmMz).
      expect(
        decodeLnurlBech32(
          'LNURL1DP68GURN8GHJ7MRWDE6JUARPDA3X7APWDAEXWTMVDE6HYMRS9A5RW7RDF4AQ3UQ70S',
        ),
        'https://lnnu.taobot.org/lnurlp/h7xmMz',
      );
    });

    test('checksum rusak ditolak', () {
      expect(
        () => decodeLnurlBech32(
          'LNURL1DP68GURN8GHJ7MRWDE6JUARPDA3X7APWDAEXWTMVDE6HYMRS9A5RW7RDF4AQ3UQ70X',
        ),
        throwsA(
          isA<LnurlPayException>().having(
            (e) => e.kind,
            'kind',
            LnurlPayErrorKind.invalid,
          ),
        ),
      );
    });
  });

  group('lnurlPayUrl', () {
    test('lightning address ke well-known', () {
      expect(
        lnurlPayUrl('Murid.Satu@Sekolah.Example').toString(),
        'https://sekolah.example/.well-known/lnurlp/Murid.Satu',
      );
    });

    test('host privat literal ditolak', () {
      expect(
        () => validateLnurlUrl(Uri.parse('https://192.168.1.1/lnurlp/x')),
        throwsA(
          isA<LnurlPayException>().having(
            (e) => e.kind,
            'kind',
            LnurlPayErrorKind.invalid,
          ),
        ),
      );
      expect(
        () => validateLnurlUrl(Uri.parse('http://lnnu.taobot.org/lnurlp/x')),
        throwsA(isA<LnurlPayException>()),
      );
      expect(
        () => validateLnurlUrl(Uri.parse('https://localhost/lnurlp/x')),
        throwsA(isA<LnurlPayException>()),
      );
    });
  });

  group('isPublicAddress', () {
    test('privat/loopback/link-local bukan publik', () {
      for (final ip in [
        '10.0.0.1',
        '172.16.0.1',
        '192.168.0.1',
        '127.0.0.1',
        '169.254.1.1',
        '100.64.0.1',
        '224.0.0.1',
        '::1',
        'fd00::1',
        'fe80::1',
      ]) {
        expect(isPublicAddress(InternetAddress(ip)), isFalse, reason: ip);
      }
      expect(isPublicAddress(InternetAddress('135.126.219.164')), isTrue);
      expect(isPublicAddress(InternetAddress('2606:4700::1')), isTrue);
    });
  });

  group('LnurlPayService', () {
    // Invoice vektor tes 15.000 nusan (lnnu150u).
    const invoice251 =
        'lnnu150u1p4sejgqpp5zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zygsnp4qg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zyg3zydq9w3jhx5ch5pq';

    LnurlPayService serviceWith(Map<String, Object?> responses) {
      return LnurlPayService(
        fetchJson: (url) async {
          final key = url.path.contains('callback') ? 'callback' : 'params';
          final value = responses[key];
          if (value == null) throw StateError('tidak ada fake $key');
          return value;
        },
      );
    }

    test('resolve + invoice nominal persis lolos', () async {
      final service = serviceWith({
        'params': {
          'tag': 'payRequest',
          'callback': 'https://lnnu.taobot.org/lnurlp/callback',
          'minSendable': 1000,
          'maxSendable': 1000000000,
          'metadata': '[["text/plain","NuKids Uji Satu"]]',
        },
        'callback': {'pr': invoice251},
      });
      final params = await service.fetchParams('murid@lnnu.taobot.org');
      expect(params.description, 'NuKids Uji Satu');
      expect(params.minSendableMsat, BigInt.from(1000));
      final invoice = await service.fetchInvoice(params, BigInt.from(15000000));
      expect(invoice, invoice251);
    });

    test('nominal di luar rentang ditolak sebelum callback', () async {
      final service = serviceWith({
        'params': {
          'tag': 'payRequest',
          'callback': 'https://lnnu.taobot.org/lnurlp/callback',
          'minSendable': 1000000,
          'maxSendable': 2000000,
        },
      });
      final params = await service.fetchParams('murid@lnnu.taobot.org');
      expect(
        () => service.fetchInvoice(params, BigInt.from(251000)),
        throwsA(
          isA<LnurlPayException>().having(
            (e) => e.kind,
            'kind',
            LnurlPayErrorKind.amountOutOfRange,
          ),
        ),
      );
    });

    test('invoice callback nominal beda ditolak', () async {
      final service = serviceWith({
        'params': {
          'tag': 'payRequest',
          'callback': 'https://lnnu.taobot.org/lnurlp/callback',
          'minSendable': 1000,
          'maxSendable': 1000000000,
        },
        'callback': {'pr': invoice251},
      });
      final params = await service.fetchParams('murid@lnnu.taobot.org');
      expect(
        () => service.fetchInvoice(params, BigInt.from(1000000)),
        throwsA(
          isA<LnurlPayException>().having(
            (e) => e.kind,
            'kind',
            LnurlPayErrorKind.invoiceMismatch,
          ),
        ),
      );
    });

    test('status ERROR server diteruskan sebagai rejected', () async {
      final service = serviceWith({
        'params': {'status': 'ERROR', 'reason': 'link tidak aktif'},
      });
      expect(
        () => service.fetchParams('murid@lnnu.taobot.org'),
        throwsA(
          isA<LnurlPayException>().having(
            (e) => e.kind,
            'kind',
            LnurlPayErrorKind.rejected,
          ),
        ),
      );
    });
  });
}
