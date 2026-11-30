import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/store_order_history.dart';
import 'package:nux_wallet/services/store_settings.dart';
import 'package:nux_wallet/utils/store_mode_logic.dart';
import 'package:nux_wallet/utils/store_receipt.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_test_db.dart';

StoreReceiptLabels _labels() => StoreReceiptLabels(
  customerLabel: 'Pelanggan',
  dateLabel: 'Tanggal',
  billNoLabel: 'Bill',
  tokenNoLabel: 'Tag/Outlet',
  itemHeader: 'Item',
  amountHeader: 'Jumlah',
  discountLabel: 'Diskon Item',
  orderDiscountLabel: 'Diskon Order',
  grandTotalLabel: 'Bayar',
  cashLabel: 'Tunai',
  changeLabel: 'Kembalian',
  qrisLabel: 'QRIS',
  promoLabel: 'Tanpa pembayaran (promosi)',
  noteWord: 'Cat.',
  reprintBanner: '*** REPRINT ***',
  reprintLabel: 'Reprint',
  cashierLabel: 'Kasir',
  pointsDiscountLabel: (p) => 'Pot. ($p nusan)',
  taxLabel: (rate) => 'Pajak ($rate%)',
  pointsRuleText: (rate) => '1 nusan = pot. Rp$rate',
);

/// Pajak penjualan Tokow (keputusan NUX 30 Nov 2026):
/// tarif (%) di Pengaturan + fix ON/OFF bawaan + on/off per
/// nota di halaman bayar — GRATIS untuk semua tier, bukan
/// bagian gerbang lisensi. Pajak dihitung dari sisa sesudah
/// SEMUA diskon (termasuk diskon poin), dibulatkan ke bawah,
/// tampil sebagai baris sendiri di total & struk, dan
/// tersimpan per record (taxRp + tarifnya).

CompletedOrder _taxedOrder() => buildCompletedOrder(
  id: 't1',
  time: DateTime(2026, 11, 30, 10, 0),
  lines: const [
    OrderLine(label: 'Kopi', unitPriceRp: 50000, qty: 2),
  ],
  orderDiscount: null,
  paymentHashHex: null,
  payMethod: payMethodCash,
  cashReceivedRp: 111000,
  taxRp: 11000,
  taxRatePercent: 11,
);

void main() {
  group('hitung pajak (murni)', () {
    test('11% dari 100.000 = 11.000', () {
      expect(taxAmountRp(baseRp: 100000, ratePercent: 11), 11000);
    });

    test('dibulatkan ke bawah: 11% dari 10.005 = 1.100', () {
      expect(taxAmountRp(baseRp: 10005, ratePercent: 11), 1100);
    });

    test('tarif 0 / basis 0 / basis negatif → 0', () {
      expect(taxAmountRp(baseRp: 100000, ratePercent: 0), 0);
      expect(taxAmountRp(baseRp: 0, ratePercent: 11), 0);
      expect(taxAmountRp(baseRp: -5000, ratePercent: 11), 0);
    });

    test('tarif di atas 100 dijepit ke 100', () {
      expect(taxAmountRp(baseRp: 10000, ratePercent: 150), 10000);
    });

    test('total akhir = sisa sesudah diskon + pajak', () {
      const lines = [
        OrderLine(label: 'Kopi', unitPriceRp: 50000, qty: 2),
      ];
      // Tanpa diskon: 100.000 + 11.000.
      expect(
        orderGrandTotalRp(lines, null, taxRp: 11000),
        111000,
      );
      // Dengan diskon poin 5.000: pajak dihitung pemanggil
      // dari 95.000 → 10.450; total 95.000 + 10.450.
      expect(
        orderGrandTotalRp(
          lines,
          null,
          pointsDiscountRp: 5000,
          taxRp: 10450,
        ),
        105450,
      );
      // Tanpa pajak perilaku lama tidak berubah.
      expect(orderGrandTotalRp(lines, null), 100000);
    });
  });

  group('pengaturan pajak', () {
    test('bawaan: mati, tarif 11', () {
      const s = StoreSettings.defaults;
      expect(s.taxEnabled, isFalse);
      expect(s.taxRatePercent, 11);
    });

    test('round-trip JSON mempertahankan tarif + saklar', () {
      const s = StoreSettings(taxEnabled: true, taxRatePercent: 25);
      final back = decodeStoreSettings(encodeStoreSettings(s));
      expect(back, s);
      expect(back.taxEnabled, isTrue);
      expect(back.taxRatePercent, 25);
    });

    test('tarif tak sah jatuh ke 11; simpanan lama tanpa field '
        'jatuh ke bawaan', () {
      final bad = StoreSettings.fromJson({
        'taxEnabled': true,
        'taxRatePercent': 150,
      });
      expect(bad.taxRatePercent, 11);
      final legacy = StoreSettings.fromJson({'storeName': 'Toko Lama'});
      expect(legacy.taxEnabled, isFalse);
      expect(legacy.taxRatePercent, 11);
    });
  });

  group('record berpajak', () {
    test('buildCompletedOrder: grand memuat pajak, field tersimpan', () {
      final order = _taxedOrder();
      expect(order.subtotalRp, 100000);
      expect(order.grandTotalRp, 111000);
      expect(order.taxRp, 11000);
      expect(order.taxRatePercent, 11);
    });

    test('round-trip JSON + kesetaraan', () {
      final order = _taxedOrder();
      final decoded = CompletedOrder.fromJson(order.toJson())!;
      expect(decoded, order);
      expect(decoded.taxRp, 11000);
      expect(decoded.taxRatePercent, 11);
    });

    test('record lama tanpa field pajak terbaca 0', () {
      final order = buildCompletedOrder(
        time: DateTime(2026, 11, 30),
        lines: const [OrderLine(label: 'Teh', unitPriceRp: 3000, qty: 1)],
        orderDiscount: null,
        paymentHashHex: null,
      );
      final decoded = CompletedOrder.fromJson(order.toJson())!;
      expect(decoded.taxRp, 0);
      expect(decoded.taxRatePercent, 0);
    });

    test('tersimpan lewat SQLite (skema v6) & terbaca kembali', () async {
      SharedPreferences.setMockInitialValues({});
      final store = StoreOrderHistoryStore(
        database: newTestStoreDatabase(),
      );
      await store.append(_taxedOrder());
      final loaded = await store.load();
      expect(loaded.length, 1);
      expect(loaded.single.taxRp, 11000);
      expect(loaded.single.taxRatePercent, 11);
      expect(loaded.single.grandTotalRp, 111000);
    });
  });

  group('struk berpajak', () {
    test('data struk membawa pajak; baris pajak tampil sebelum total',
        () {
      final data = buildStoreReceiptData(
        record: _taxedOrder(),
        settings: StoreSettings.defaults,
        shopName: 'Toko',
        footerText: '',
        outletId: '',
      );
      expect(data.taxRp, 11000);
      expect(data.taxRatePercent, 11);
      expect(data.grandTotalRp, 111000);
      final lines = storeReceiptTextLines(
        buildStoreReceiptElements(data, _labels()),
      );
      final taxIdx = lines.indexWhere((l) => l.contains('Pajak (11%)'));
      final totalIdx = lines.indexWhere((l) => l.startsWith('Bayar'));
      expect(taxIdx, isNot(-1));
      expect(lines[taxIdx], contains('+Rp11.000'));
      expect(taxIdx, lessThan(totalIdx));
    });

    test('tanpa pajak tidak ada baris pajak', () {
      final order = buildCompletedOrder(
        time: DateTime(2026, 11, 30),
        lines: const [OrderLine(label: 'Teh', unitPriceRp: 3000, qty: 1)],
        orderDiscount: null,
        paymentHashHex: null,
      );
      final data = buildStoreReceiptData(
        record: order,
        settings: StoreSettings.defaults,
        shopName: 'Toko',
        footerText: '',
        outletId: '',
      );
      final lines = storeReceiptTextLines(
        buildStoreReceiptElements(data, _labels()),
      );
      expect(lines.any((l) => l.contains('Pajak')), isFalse);
    });
  });
}
