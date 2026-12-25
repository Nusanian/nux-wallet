import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:ldk_node/src/generated/lib.dart';
import 'package:nux_wallet/services/lsp_service.dart';

ChannelDetails _channel({
  required bool usable,
  required int inboundMsat,
  int outboundMsat = 0,
  int? reserveSats,
}) {
  return ChannelDetails(
    channelId: ChannelId(
        data: U8Array32(Uint8List.fromList(List.filled(32, 1)))),
    counterpartyNodeId: PublicKey(hex: '02${'11' * 32}'),
    channelValueSats: BigInt.from(25000),
    userChannelId:
        UserChannelId(data: Uint8List.fromList(List.filled(16, 0))),
    feerateSatPer1000Weight: 1000,
    outboundCapacityMsat: BigInt.from(outboundMsat),
    inboundCapacityMsat: BigInt.from(inboundMsat),
    isOutbound: false,
    isChannelReady: usable,
    isUsable: usable,
    unspendablePunishmentReserve:
        reserveSats == null ? null : BigInt.from(reserveSats),
    counterpartyUnspendablePunishmentReserve: BigInt.from(1000),
    nextOutboundHtlcLimitMsat: BigInt.zero,
    nextOutboundHtlcMinimumMsat: BigInt.zero,
    inboundHtlcMinimumMsat: BigInt.from(1000),
    config: ChannelConfig(
      forwardingFeeProportionalMillionths: 0,
      forwardingFeeBaseMsat: 0,
      cltvExpiryDelta: 72,
      maxDustHtlcExposure:
          MaxDustHTLCExposure_FeeRateMultiplier(BigInt.from(1000)),
      forceCloseAvoidanceMaxFeeSatoshis: BigInt.from(1000),
      acceptUnderpayingHtlcs: false,
    ),
  );
}

void main() {
  group('totalUsableInboundCapacityMsat', () {
    test('tanpa channel: nol', () {
      expect(totalUsableInboundCapacityMsat([]), BigInt.zero);
    });

    test('hanya channel usable yang dijumlahkan', () {
      final channels = [
        _channel(usable: true, inboundMsat: 1525000),
        _channel(usable: false, inboundMsat: 9000000),
      ];
      expect(totalUsableInboundCapacityMsat(channels),
          BigInt.from(1525000));
    });

    test('beberapa channel usable dijumlahkan', () {
      final channels = [
        _channel(usable: true, inboundMsat: 1000000),
        _channel(usable: true, inboundMsat: 2500000),
        _channel(usable: false, inboundMsat: 4000000),
      ];
      expect(totalUsableInboundCapacityMsat(channels),
          BigInt.from(3500000));
    });
  });

  group('largestUsableInboundCapacityMsatOf', () {
    test('tanpa channel: nol', () {
      expect(largestUsableInboundCapacityMsatOf([]), BigInt.zero);
    });

    test('mengambil channel usable terbesar, bukan total', () {
      // Kasus 18 Des 2026: channel 1.750 ruang terima 1.250,
      // channel 1.000 ruang terima 0 — plafon satu pembayaran
      // adalah 1.250, bukan gabungan.
      final channels = [
        _channel(usable: true, inboundMsat: 125000000000),
        _channel(usable: true, inboundMsat: 0),
        _channel(usable: false, inboundMsat: 900000000000),
      ];
      expect(largestUsableInboundCapacityMsatOf(channels),
          BigInt.from(125000000000));
    });
  });

  group('usableInboundCapacityMsatOf', () {
    test('channel usable: ruang terima = inbound-nya', () {
      expect(
        usableInboundCapacityMsatOf(
          _channel(usable: true, inboundMsat: 14005000),
        ),
        BigInt.from(14005000),
      );
    });

    test('channel belum usable: ruang terima nol walau inbound ada', () {
      expect(
        usableInboundCapacityMsatOf(
          _channel(usable: false, inboundMsat: 9000000),
        ),
        BigInt.zero,
      );
    });
  });

  group('channelReserveMsatOf', () {
    test('cadangan = saldo terhitung dikurangi kapasitas keluar', () {
      // Saldo keluar 10.995 nusan, reserve 1.000 nusan (kasus
      // channel JIT tangkapan layar NUX 3 Des 2026).
      expect(
        channelReserveMsatOf(
          _channel(
            usable: true,
            inboundMsat: 14005000,
            outboundMsat: 10995000,
            reserveSats: 1000,
          ),
        ),
        BigInt.from(1000000),
      );
    });

    test('cadangan dibatasi kapasitas keluar channel', () {
      // Reserve 1.000 nusan tetapi saldo keluar tinggal 500.
      expect(
        channelReserveMsatOf(
          _channel(
            usable: true,
            inboundMsat: 1000000,
            outboundMsat: 500000,
            reserveSats: 1000,
          ),
        ),
        BigInt.from(500000),
      );
    });

    test('channel bersaldo nol: cadangan nol, bukan saldo hantu', () {
      expect(
        channelReserveMsatOf(
          _channel(usable: true, inboundMsat: 1000000),
        ),
        BigInt.zero,
      );
    });
  });

  group('chooseReceiveInvoiceRoute', () {
    test('amountless: tetap JIT walau kapasitas besar', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: null,
          usableInboundCapacityMsat: BigInt.from(100000000),
        ),
        ReceiveInvoiceRoute.jit,
      );
    });

    test('kapasitas cukup untuk nominal di bawah minimum JIT: biasa', () {
      // Kasus yang memotivasi Jalur 1: menerima 995 nusan lewat
      // jalur yang sudah jadi (ruang terima 1.525 nusan) — invoice
      // JIT akan ditolak minimum 1.000, invoice biasa tidak.
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(995000),
          usableInboundCapacityMsat: BigInt.from(1525000),
        ),
        ReceiveInvoiceRoute.regular,
      );
    });

    test('kapasitas persis sama dengan nominal: biasa', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.from(5000000),
        ),
        ReceiveInvoiceRoute.regular,
      );
    });

    test('kapasitas kurang 1 msat dari nominal: JIT', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.from(4999999),
        ),
        ReceiveInvoiceRoute.jit,
      );
    });

    test('belum ada channel usable: JIT', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(5000000),
          usableInboundCapacityMsat: BigInt.zero,
        ),
        ReceiveInvoiceRoute.jit,
      );
    });

    test('nominal besar di atas kapasitas: JIT', () {
      expect(
        chooseReceiveInvoiceRoute(
          amountMsat: BigInt.from(40000000),
          usableInboundCapacityMsat: BigInt.from(1525000),
        ),
        ReceiveInvoiceRoute.jit,
      );
    });
  });

  group('receiveExceedsReceivable', () {
    test('nominal di bawah ruang: tidak melebihi', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: BigInt.from(7000000),
          receivableMsat: BigInt.from(7000000),
        ),
        isFalse,
      );
    });

    test('nominal sama persis dengan ruang: tidak melebihi', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: BigInt.from(15000000),
          receivableMsat: BigInt.from(15000000),
        ),
        isFalse,
      );
    });

    test('kasus 3 Des 2026: invoice 15.000, ruang ~7.000: melebihi', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: BigInt.from(15000000),
          receivableMsat: BigInt.from(7000000),
        ),
        isTrue,
      );
    });

    test('ruang nol: nominal berapa pun melebihi', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: BigInt.from(1000000),
          receivableMsat: BigInt.zero,
        ),
        isTrue,
      );
    });

    test('nominal belum terisi: tidak melebihi', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: null,
          receivableMsat: BigInt.from(7000000),
        ),
        isFalse,
      );
    });

    test('ruang belum terukur: tidak melebihi (diam, bukan menebak)', () {
      expect(
        receiveExceedsReceivable(
          amountMsat: BigInt.from(15000000),
          receivableMsat: null,
        ),
        isFalse,
      );
    });
  });

  group('receiveIsOfflineContext', () {
    test('boot normal tanpa tautan jembatan: bukan konteks offline', () {
      // Kasus 3 Des 2026: sesi jembatan aktif tapi BELUM tertaut
      // (bridgeLinked false) bukan konteks offline — niat sesi
      // (sessionActive) tidak diteruskan ke predikat ini; pemanggil
      // wajib meneruskan isLinked, bukan sessionActive.
      expect(
        receiveIsOfflineContext(bootedOffline: false, bridgeLinked: false),
        isFalse,
      );
    });

    test('boot offline saja: konteks offline', () {
      expect(
        receiveIsOfflineContext(bootedOffline: true, bridgeLinked: false),
        isTrue,
      );
    });

    test('jembatan tertaut saja: konteks offline', () {
      expect(
        receiveIsOfflineContext(bootedOffline: false, bridgeLinked: true),
        isTrue,
      );
    });

    test('keduanya: konteks offline', () {
      expect(
        receiveIsOfflineContext(bootedOffline: true, bridgeLinked: true),
        isTrue,
      );
    });
  });

  group('staticCodeIsActive', () {
    test('kapasitas terima nol: kode nonaktif', () {
      expect(
        staticCodeIsActive(usableInboundCapacityMsat: BigInt.zero),
        isFalse,
      );
    });

    test('kapasitas terima positif sekecil apa pun: kode aktif', () {
      expect(
        staticCodeIsActive(usableInboundCapacityMsat: BigInt.one),
        isTrue,
      );
      expect(
        staticCodeIsActive(
            usableInboundCapacityMsat: BigInt.from(20000000000)),
        isTrue,
      );
    });
  });
}
