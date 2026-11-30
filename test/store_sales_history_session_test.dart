import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/store_sales_history_screen.dart';
import 'package:nux_wallet/services/store_order_history.dart';
import 'package:nux_wallet/theme.dart';
import 'package:nux_wallet/utils/store_mode_logic.dart';
import 'package:nux_wallet/utils/store_receipt.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_test_db.dart';

/// Regresi temuan NUX 30 Nov 2026 (Tokow #7): data per nota
/// pada sesi yang sedang berjalan — filter "Sesi Ini" di
/// Riwayat Penjualan.
///
/// Bawaan tetap Hari Ini; chip "Sesi Ini" menampilkan hanya
/// nota yang shiftOpenedMs-nya sama dengan shift yang sedang
/// berjalan (tanpa peduli tanggal — sesi boleh menyeberang
/// tengah malam); nota tanpa cap shift tidak ikut. Tanpa
/// shift berjalan chipnya nonaktif.
final _labels = StoreReceiptLabels(
  customerLabel: '',
  dateLabel: '',
  billNoLabel: 'Bill',
  tokenNoLabel: 'Tag/Outlet',
  itemHeader: '',
  amountHeader: '',
  discountLabel: '',
  orderDiscountLabel: '',
  grandTotalLabel: '',
  cashLabel: '',
  changeLabel: '',
  qrisLabel: '',
  promoLabel: '',
  noteWord: '',
  reprintBanner: '',
  reprintLabel: '',
  cashierLabel: '',
  pointsDiscountLabel: _pointsLabel,
  taxLabel: (rate) => 'Pajak ($rate%)',
  pointsRuleText: (_) => '',
);

String _pointsLabel(int points) => 'Pot. ($points nusan)';

CompletedOrder _nota({
  required DateTime time,
  required String customer,
  int? shiftMs,
}) {
  return buildCompletedOrder(
    time: time,
    lines: const [
      OrderLine(label: 'Kopi', unitPriceRp: 5000, qty: 1),
    ],
    orderDiscount: null,
    paymentHashHex: 'ab12',
    customerName: customer,
  ).withReceiptMeta(shiftOpenedMs: shiftMs);
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('konten tidak tampil: $finder');
}

void main() {
  group('filter Sesi Ini di Riwayat Penjualan', () {
    testWidgets('hanya nota sesi berjalan; Hari Ini utuh lagi',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final history = StoreOrderHistoryStore(database: db);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final sesi = today.add(const Duration(hours: 8)).millisecondsSinceEpoch;
      final sesiLain = today
          .subtract(const Duration(days: 1))
          .add(const Duration(hours: 8))
          .millisecondsSinceEpoch;
      await tester.runAsync(() => history.save([
            _nota(
              time: today.add(const Duration(hours: 10)),
              customer: 'Nota-Sesi-A',
              shiftMs: sesi,
            ),
            _nota(
              time: today.add(const Duration(hours: 11)),
              customer: 'Nota-Sesi-Lain',
              shiftMs: sesiLain,
            ),
            _nota(
              time: today.add(const Duration(hours: 12)),
              customer: 'Nota-Tanpa-Shift',
            ),
            _nota(
              time: today
                  .subtract(const Duration(days: 1))
                  .add(const Duration(hours: 10)),
              customer: 'Nota-Kemarin-Sesi-Sama',
              shiftMs: sesi,
            ),
          ]));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StoreSalesHistoryScreen(
            receiptLabels: _labels,
            receiptDataFor: (_, __) =>
                throw UnimplementedError('tidak dipakai di tes daftar'),
            currentShiftOpenedMs: sesi,
            historyStore: history,
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Nota-Sesi-A'));

      // Bawaan Hari Ini: semua nota hari ini, kemarin tidak.
      expect(find.text('Nota-Sesi-A'), findsOneWidget);
      expect(find.text('Nota-Sesi-Lain'), findsOneWidget);
      expect(find.text('Nota-Tanpa-Shift'), findsOneWidget);
      expect(find.text('Nota-Kemarin-Sesi-Sama'), findsNothing);

      // Sesi Ini: hanya nota sesi berjalan — kemarin yang
      // sesinya sama ikut (sesi menyeberang tengah malam),
      // nota sesi lain & tanpa cap shift hilang.
      await tester.tap(find.text('Sesi Ini'));
      await tester.pump();
      expect(find.text('Nota-Sesi-A'), findsOneWidget);
      expect(find.text('Nota-Kemarin-Sesi-Sama'), findsOneWidget);
      expect(find.text('Nota-Sesi-Lain'), findsNothing);
      expect(find.text('Nota-Tanpa-Shift'), findsNothing);

      // Kembali ke Hari Ini: daftar hari ini utuh lagi.
      await tester.tap(find.text('Hari Ini'));
      await tester.pump();
      expect(find.text('Nota-Sesi-A'), findsOneWidget);
      expect(find.text('Nota-Sesi-Lain'), findsOneWidget);
      expect(find.text('Nota-Tanpa-Shift'), findsOneWidget);
      expect(find.text('Nota-Kemarin-Sesi-Sama'), findsNothing);
    });

    testWidgets('tanpa shift berjalan chip Sesi Ini nonaktif',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = newTestStoreDatabase();
      final history = StoreOrderHistoryStore(database: db);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StoreSalesHistoryScreen(
            receiptLabels: _labels,
            receiptDataFor: (_, __) =>
                throw UnimplementedError('tidak dipakai di tes daftar'),
            historyStore: history,
          ),
        ),
      );
      await _pumpUntilFound(tester, find.text('Sesi Ini'));
      final chip = tester.widget<ChoiceChip>(find.ancestor(
        of: find.text('Sesi Ini'),
        matching: find.byType(ChoiceChip),
      ));
      expect(chip.onSelected, isNull);
    });
  });
}
