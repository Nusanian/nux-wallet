import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/lib.dart';
import 'package:nux_wallet/services/lsp_service.dart';

const _lspId =
    '02aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _peerId =
    '03bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

ChannelDetails _channel({
  required BigInt outboundMsat,
  BigInt? reserveSats,
  BigInt? inboundMsat,
  BigInt? counterpartyReserveSats,
  String counterpartyHex = _lspId,
  bool isOutbound = true,
  BigInt? channelValueSats,
}) {
  return ChannelDetails(
    channelId: ChannelId(
      data: U8Array32(Uint8List.fromList(List.filled(32, 1))),
    ),
    counterpartyNodeId: PublicKey(hex: counterpartyHex),
    channelValueSats: channelValueSats ?? BigInt.from(25000),
    unspendablePunishmentReserve: reserveSats,
    userChannelId: UserChannelId(data: Uint8List.fromList(List.filled(16, 0))),
    feerateSatPer1000Weight: 1000,
    outboundCapacityMsat: outboundMsat,
    inboundCapacityMsat: inboundMsat ?? BigInt.zero,
    isOutbound: isOutbound,
    isChannelReady: true,
    isUsable: true,
    counterpartyUnspendablePunishmentReserve:
        counterpartyReserveSats ?? BigInt.from(1000),
    nextOutboundHtlcLimitMsat: BigInt.zero,
    nextOutboundHtlcMinimumMsat: BigInt.zero,
    inboundHtlcMinimumMsat: BigInt.from(1000),
    config: ChannelConfig(
      forwardingFeeProportionalMillionths: 0,
      forwardingFeeBaseMsat: 0,
      cltvExpiryDelta: 72,
      maxDustHtlcExposure: MaxDustHTLCExposure_FeeRateMultiplier(
        BigInt.from(1000),
      ),
      forceCloseAvoidanceMaxFeeSatoshis: BigInt.from(1000),
      acceptUnderpayingHtlcs: false,
    ),
  );
}

void main() {
  group('countedChannelBalanceMsat', () {
    test('channel bersaldo: kapasitas keluar + cadangan penuh', () {
      // Pendana 25.000 nusan: keluar 24.000 + cadangan 1.000 sat.
      final ch = _channel(
        outboundMsat: BigInt.from(24000000),
        reserveSats: BigInt.from(1000),
        counterpartyReserveSats: BigInt.zero,
      );
      expect(countedChannelBalanceMsat(ch), BigInt.from(25000000));
    });

    test('channel saldo nol: cadangan tidak menjadi saldo hantu', () {
      // Penerima channel yang didanai pihak seberang: saldo nol,
      // cadangan tercetak 1.000 sat tidak boleh menaikkan kartu.
      final ch = _channel(
        outboundMsat: BigInt.zero,
        reserveSats: BigInt.from(1000),
        inboundMsat: BigInt.from(24000000),
      );
      expect(countedChannelBalanceMsat(ch), BigInt.zero);
    });

    test('saldo di atas cadangan: keluar + cadangan penuh', () {
      // Kapasitas keluar 500 nusan + cadangan tertahan 1.000 =
      // saldo channel 1.500 nusan utuh.
      final ch = _channel(
        outboundMsat: BigInt.from(500000),
        reserveSats: BigInt.from(1000),
        inboundMsat: BigInt.from(22500000),
      );
      expect(countedChannelBalanceMsat(ch), BigInt.from(1500000));
    });

    test('saldo di bawah cadangan tetap tampil utuh (995 JIT)', () {
      // Lapangan 29 Des 2026: terima JIT pertama 995 nusan,
      // cadangan 1.000, kapasitas keluar nol — kartu harus
      // menampilkan 995, bukan nol.
      final ch = _channel(
        outboundMsat: BigInt.zero,
        reserveSats: BigInt.from(1000),
        inboundMsat: BigInt.from(23005000),
        isOutbound: false,
      );
      expect(countedChannelBalanceMsat(ch), BigInt.from(995000));
    });

    test('tanpa cadangan (null): hanya kapasitas keluar', () {
      final ch = _channel(outboundMsat: BigInt.from(7000));
      expect(countedChannelBalanceMsat(ch), BigInt.from(7000));
    });
  });

  group('peerChannelBalanceAndReserve', () {
    test('saldo + cadangan hanya dari channel ke peer itu', () {
      // Lapangan 19 Nov 2026: channel langsung bersaldo 15.000
      // nusan dengan reserve 3.000; channel LSP tidak ikut.
      final channels = [
        _channel(
          outboundMsat: BigInt.from(12000000),
          reserveSats: BigInt.from(3000),
          counterpartyHex: _peerId,
        ),
        _channel(
          outboundMsat: BigInt.from(5000000000),
          reserveSats: BigInt.from(100000),
        ),
      ];
      final result = peerChannelBalanceAndReserve(channels, _peerId);
      expect(result.balanceMsat, BigInt.from(15000000));
      expect(result.reserveMsat, BigInt.from(3000000));
    });

    test('channel saldo nol: cadangan tidak tampil sebagai tertahan', () {
      final channels = [
        _channel(
          outboundMsat: BigInt.zero,
          reserveSats: BigInt.from(3000),
          inboundMsat: BigInt.from(24000000),
          counterpartyHex: _peerId,
        ),
      ];
      final result = peerChannelBalanceAndReserve(channels, _peerId);
      expect(result.balanceMsat, BigInt.zero);
      expect(result.reserveMsat, BigInt.zero);
    });

    test('peer null atau tanpa channel: nol, nol', () {
      final channels = [
        _channel(
          outboundMsat: BigInt.from(12000000),
          reserveSats: BigInt.from(3000),
          counterpartyHex: _peerId,
        ),
      ];
      final noPeer = peerChannelBalanceAndReserve(channels, null);
      expect(noPeer.balanceMsat, BigInt.zero);
      expect(noPeer.reserveMsat, BigInt.zero);
      final other = peerChannelBalanceAndReserve(channels, _lspId);
      expect(other.balanceMsat, BigInt.zero);
      expect(other.reserveMsat, BigInt.zero);
    });
  });

  group('splitBalanceBySource', () {
    test('memisahkan JIT, Self, dan channel langsung', () {
      final channels = [
        // Channel JIT: ke LSP, didanai LSP (inbound).
        _channel(outboundMsat: BigInt.from(5000000), isOutbound: false),
        // Channel self-funded: ke LSP, didanai sendiri (outbound).
        _channel(outboundMsat: BigInt.from(3000000)),
        // Channel langsung: pihak seberang bukan LSP.
        _channel(outboundMsat: BigInt.from(1000000), counterpartyHex: _peerId),
      ];
      final split = splitBalanceBySource(channels, _lspId);
      expect(split.jitMsat, BigInt.from(5000000));
      expect(split.selfFundedMsat, BigInt.from(3000000));
      expect(split.directMsat, BigInt.from(1000000));
      expect(
        split.jitMsat + split.selfFundedMsat + split.directMsat,
        BigInt.from(9000000),
      );
    });

    test('cadangan hantu channel langsung tidak bocor ke rincian', () {
      final channels = [
        _channel(outboundMsat: BigInt.from(5000000)),
        _channel(
          outboundMsat: BigInt.zero,
          reserveSats: BigInt.from(1000),
          inboundMsat: BigInt.from(24000000),
          counterpartyHex: _peerId,
        ),
      ];
      final split = splitBalanceBySource(channels, _lspId);
      expect(split.directMsat, BigInt.zero);
      expect(split.selfFundedMsat, BigInt.from(5000000));
      expect(split.jitMsat, BigInt.zero);
    });

    test('channel langsung masuk (penerima) tetap langsung', () {
      // Pihak yang menerima channel langsung melihatnya inbound —
      // arah tidak boleh memindahkannya ke JIT.
      final channels = [
        _channel(
          outboundMsat: BigInt.from(2000000),
          counterpartyHex: _peerId,
          isOutbound: false,
        ),
      ];
      final split = splitBalanceBySource(channels, _lspId);
      expect(split.directMsat, BigInt.from(2000000));
      expect(split.jitMsat, BigInt.zero);
      expect(split.selfFundedMsat, BigInt.zero);
    });

    test('ID LSP dicocokkan tanpa peka huruf besar/kecil', () {
      final channels = [_channel(outboundMsat: BigInt.from(7000))];
      final split = splitBalanceBySource(channels, _lspId.toUpperCase());
      expect(split.selfFundedMsat, BigInt.from(7000));
      expect(split.jitMsat, BigInt.zero);
      expect(split.directMsat, BigInt.zero);
    });

    test('daftar kosong menghasilkan nol untuk ketiganya', () {
      final split = splitBalanceBySource(const [], _lspId);
      expect(split.jitMsat, BigInt.zero);
      expect(split.selfFundedMsat, BigInt.zero);
      expect(split.directMsat, BigInt.zero);
    });
  });

  group('channelReserveMsatOf', () {
    test('self-funded tanpa cadangan tercetak: cadangan 1% tampil', () {
      // Lapangan 2 Jan 2027: channel self-funded 1.750 NUX,
      // saldo tampil 1.732,5, baris "Dicadangkan" tidak muncul
      // karena unspendablePunishmentReserve null — cadangan
      // 17,5 NUX diturunkan dari saldo lokal dikurangi kapasitas
      // keluar.
      final ch = _channel(
        channelValueSats: BigInt.from(175000000000),
        outboundMsat: BigInt.from(173250000000000),
        counterpartyReserveSats: BigInt.zero,
      );
      expect(channelReserveMsatOf(ch), BigInt.from(1750000000000));
    });

    test('self-funded penuh ruang terima nol: cadangan tetap tampil', () {
      // QA build 153, 3 Jan 2027: channel 1.750 NUX saldo tampil
      // 1.732,5 ruang terima 0 tanpa baris cadangan, sedangkan
      // channel 250 NUX menampilkannya. Kapasitas masuk terpotong
      // di nol saat saldo lawan di bawah cadangan lawan, jadi
      // mengurangkan cadangan lawan penuh mengecilkan saldo lokal
      // turunan tepat sebesar cadangan itu.
      final ch = _channel(
        channelValueSats: BigInt.from(175000000000),
        outboundMsat: BigInt.from(173250000000000),
        inboundMsat: BigInt.zero,
        counterpartyReserveSats: BigInt.from(1750000000),
      );
      expect(channelReserveMsatOf(ch), BigInt.from(1750000000000));
    });

    test('self-funded bersaldo nol: cadangan tetap nol', () {
      final ch = _channel(
        outboundMsat: BigInt.zero,
        inboundMsat: BigInt.from(24000000),
      );
      expect(channelReserveMsatOf(ch), BigInt.zero);
    });
  });
}
