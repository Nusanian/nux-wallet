import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/onchain_send.dart';

void main() {
  group('validateOnchainAddress bech32', () {
    const nu = 'nu1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysnfpqwnj';
    const tn = 'tn1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysn94gs7l';

    test('alamat mainnet sah di kulit mainnet', () {
      expect(validateOnchainAddress(nu, isTestnet: false), isNull);
    });

    test('alamat testnet sah di kulit testnet', () {
      expect(validateOnchainAddress(tn, isTestnet: true), isNull);
    });

    test('jaringan tertukar ditolak sebagai wrongNetwork', () {
      expect(validateOnchainAddress(nu, isTestnet: true),
          OnchainAddressProblem.wrongNetwork);
      expect(validateOnchainAddress(tn, isTestnet: false),
          OnchainAddressProblem.wrongNetwork);
    });

    test('P2WSH 32 byte sah', () {
      expect(
          validateOnchainAddress(
              'nu1qqqqsyqcyq5rqwzqfpg9scrgwpugpzysnzs23v9ccrydpk8qarc0sc8la77',
              isTestnet: false),
          isNull);
    });

    test('checksum rusak ditolak', () {
      final rusak = '${nu.substring(0, nu.length - 1)}q';
      expect(validateOnchainAddress(rusak, isTestnet: false),
          OnchainAddressProblem.invalid);
    });

    test('huruf campuran besar-kecil ditolak', () {
      expect(
          validateOnchainAddress('Nu1${nu.substring(3)}',
              isTestnet: false),
          OnchainAddressProblem.invalid);
    });

    test('huruf besar semua sah', () {
      expect(validateOnchainAddress(nu.toUpperCase(), isTestnet: false),
          isNull);
    });

    test('URI BIP21 dinormalisasi', () {
      expect(
          validateOnchainAddress('nusacoin:$nu?amount=1.5',
              isTestnet: false),
          isNull);
      expect(normalizeOnchainAddress('bitcoin:$tn'), tn);
    });

    test('kosong', () {
      expect(validateOnchainAddress('  ', isTestnet: false),
          OnchainAddressProblem.empty);
    });
  });

  group('validateOnchainAddress base58', () {
    test('P2PKH/P2SH mainnet sah di mainnet', () {
      expect(
          validateOnchainAddress('NKuzPnNtxubufwT9MvNKJ557TRPWe1jGDF',
              isTestnet: false),
          isNull);
      expect(
          validateOnchainAddress('XBMG4AwEasoBfUX3u9hKxq4RJX4GCHZ7S5',
              isTestnet: false),
          isNull);
    });

    test('base58 mainnet di kulit testnet = wrongNetwork', () {
      expect(
          validateOnchainAddress('NKuzPnNtxubufwT9MvNKJ557TRPWe1jGDF',
              isTestnet: true),
          OnchainAddressProblem.wrongNetwork);
    });

    test('base58 testnet sah di testnet, salah di mainnet', () {
      expect(
          validateOnchainAddress('mfWyW5fc9NUj75YAnFgoRLrjxgLDn2MMth',
              isTestnet: true),
          isNull);
      expect(
          validateOnchainAddress('mfWyW5fc9NUj75YAnFgoRLrjxgLDn2MMth',
              isTestnet: false),
          OnchainAddressProblem.wrongNetwork);
    });

    test('checksum base58 rusak ditolak', () {
      expect(
          validateOnchainAddress('NKuzPnNtxubufwT9MvNKJ557TRPWe1jGDG',
              isTestnet: false),
          OnchainAddressProblem.invalid);
    });

    test('teks bukan alamat ditolak', () {
      expect(validateOnchainAddress('halo dunia', isTestnet: false),
          OnchainAddressProblem.invalid);
    });
  });

  group('perhitungan biaya', () {
    test('tarif kwu: 1 nusan/vB = 250, dibulatkan ke atas', () {
      expect(feeRateSatPerKwu(1.0), BigInt.from(250));
      expect(feeRateSatPerKwu(2.5), BigInt.from(625));
      expect(feeRateSatPerKwu(1.001), BigInt.from(251));
    });

    test('tarif di bawah minimum dinaikkan ke 250', () {
      expect(feeRateSatPerKwu(0.5), BigInt.from(250));
    });

    test('perkiraan biaya = tarif x 250 vB ke atas', () {
      expect(estimateSendFeeSats(1.0), BigInt.from(250));
      expect(estimateSendFeeSats(3.2), BigInt.from(800));
    });

    test('kirim-semua diterima = spendable - biaya, lantai nol', () {
      expect(
          estimateSendAllReceivedSats(
              spendableSats: BigInt.from(100000),
              estimatedFeeSats: BigInt.from(250)),
          BigInt.from(99750));
      expect(
          estimateSendAllReceivedSats(
              spendableSats: BigInt.from(100),
              estimatedFeeSats: BigInt.from(250)),
          BigInt.zero);
    });

    test('nominal persis harus menyisakan biaya', () {
      expect(
          exactAmountFits(
              amountSats: BigInt.from(99750),
              spendableSats: BigInt.from(100000),
              estimatedFeeSats: BigInt.from(250)),
          isTrue);
      expect(
          exactAmountFits(
              amountSats: BigInt.from(99751),
              spendableSats: BigInt.from(100000),
              estimatedFeeSats: BigInt.from(250)),
          isFalse);
    });
  });
}
