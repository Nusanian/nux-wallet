import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/services/saved_invoices.dart';
import 'package:shared_preferences/shared_preferences.dart';

SavedInvoice _entry(String hash, int createdSecs, int expiresSecs,
        {BigInt? amount, String? route}) =>
    SavedInvoice(
      invoice: 'lntn-example-$hash',
      paymentHashHex: hash,
      amountMsat: amount ?? BigInt.from(5000000),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdSecs * 1000),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(expiresSecs * 1000),
      route: route,
    );

const _hashA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _hashB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SavedInvoice json', () {
    test('roundtrip utuh', () {
      final e = _entry(_hashA, 1000, 4600);
      final back = SavedInvoice.fromJson(e.toJson());
      expect(back, isNotNull);
      expect(back!.invoice, e.invoice);
      expect(back.paymentHashHex, _hashA);
      expect(back.amountMsat, e.amountMsat);
      expect(back.createdAt, e.createdAt);
      expect(back.expiresAt, e.expiresAt);
    });

    test('jalur invoice ikut tersimpan dan terbaca kembali', () {
      final e = _entry(_hashA, 1000, 4600, route: 'jit');
      expect(SavedInvoice.fromJson(e.toJson())!.route, 'jit');
      // Simpanan lama tanpa jalur: route null, bukan entri rusak.
      final legacy = _entry(_hashA, 1000, 4600).toJson();
      expect(legacy.containsKey('route'), isFalse);
      expect(SavedInvoice.fromJson(legacy)!.route, isNull);
    });

    test('invoice JIT masih berlaku dipulihkan, simpanan lama tidak',
        () {
      // 1 Jan 2027: intercept JIT tersimpan persisten di LSP;
      // invoice baru nominal sama membakar kuota pending LSPS2.
      expect(
          _entry(_hashA, 1000, 4600, route: 'jit')
              .restorable(isHoldRecorded: false),
          isTrue);
      expect(_entry(_hashA, 1000, 4600).restorable(isHoldRecorded: false),
          isFalse);
      expect(
          _entry(_hashA, 1000, 4600, route: 'regular')
              .restorable(isHoldRecorded: false),
          isTrue);
      expect(
          _entry(_hashA, 1000, 4600, route: 'hold')
              .restorable(isHoldRecorded: false),
          isTrue);
      // Simpanan lama invoice tahan dikenali dari catatan hold.
      expect(_entry(_hashA, 1000, 4600).restorable(isHoldRecorded: true),
          isTrue);
    });

    test('entri rusak ditolak', () {
      expect(SavedInvoice.fromJson(null), isNull);
      expect(SavedInvoice.fromJson('teks'), isNull);
      expect(SavedInvoice.fromJson({'invoice': 'x'}), isNull);
      final e = _entry(_hashA, 1000, 4600).toJson();
      e['payment_hash'] = 'pendek';
      expect(SavedInvoice.fromJson(e), isNull);
    });
  });

  group('SavedInvoiceStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('simpan → muat urut terbaru, cari hash, hapus hash', () async {
      final store = SavedInvoiceStore();
      await store.save(_entry(_hashA, 1000, 4600));
      await store.save(_entry(_hashB, 2000, 5600));
      final list = await store.load();
      expect(list.length, 2);
      expect(list.first.paymentHashHex, _hashB);
      expect((await store.findByHash(_hashA))?.invoice,
          'lntn-example-$_hashA');
      expect(await store.findByHash('cc' * 32), isNull);
      await store.removeByHash(_hashA);
      expect((await store.load()).length, 1);
    });

    test('simpan hash yang sama = perbarui, bukan duplikat', () async {
      final store = SavedInvoiceStore();
      await store.save(_entry(_hashA, 1000, 4600));
      await store
          .save(_entry(_hashA, 1500, 5100, amount: BigInt.from(7000)));
      final list = await store.load();
      expect(list.length, 1);
      expect(list.single.amountMsat, BigInt.from(7000));
    });

    test('reusableJitInvoice: nominal sama, hidup, belum lunas',
        () async {
      final store = SavedInvoiceStore();
      await store.save(
          _entry(_hashA, 1000, 9000, route: 'jit')); // 5.000.000 msat
      await store.save(_entry(_hashB, 1500, 9000,
          route: 'jit', amount: BigInt.from(1000000)));
      final at = DateTime.fromMillisecondsSinceEpoch(3000 * 1000);
      // Nominal sama -> invoice yang itu, bukan buat baru.
      expect(
          (await store.reusableJitInvoice(
                  amountMsat: BigInt.from(5000000),
                  paidHashes: const {},
                  now: at))
              ?.paymentHashHex,
          _hashA);
      // Sudah lunas -> tidak dipakai ulang.
      expect(
          await store.reusableJitInvoice(
              amountMsat: BigInt.from(5000000),
              paidHashes: const {_hashA},
              now: at),
          isNull);
      // Kedaluwarsa -> tidak dipakai ulang.
      expect(
          await store.reusableJitInvoice(
              amountMsat: BigInt.from(5000000),
              paidHashes: const {},
              now: DateTime.fromMillisecondsSinceEpoch(9500 * 1000)),
          isNull);
      // Nominal lain -> tidak ada yang cocok.
      expect(
          await store.reusableJitInvoice(
              amountMsat: BigInt.from(7000),
              paidHashes: const {},
              now: at),
          isNull);
    });

    test('filterPendingInvoices: hanya hidup, belum lunas, '
        'jalur terbukti', () {
      const hashC =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const hashD =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
      final at = DateTime.fromMillisecondsSinceEpoch(3000 * 1000);
      final saved = [
        _entry(_hashA, 1000, 9000, route: 'jit'), // pending sah
        _entry(_hashB, 1000, 9000, route: 'regular'), // sudah lunas
        _entry(hashC, 1000, 2000, route: 'jit'), // kedaluwarsa
        _entry(hashD, 1000, 9000), // simpanan lama tanpa jalur
      ];
      final pending = filterPendingInvoices(saved,
          paidHashes: const {_hashB}, now: at);
      expect(pending.map((e) => e.paymentHashHex), [_hashA]);
      // Simpanan lama yang tercatat invoice tahan ikut tampil.
      final withHold = filterPendingInvoices(saved,
          paidHashes: const {_hashB},
          holdHashes: const {hashD},
          now: at);
      expect(withHold.map((e) => e.paymentHashHex), [_hashA, hashD]);
    });

    test('latestUnexpired melewati yang sudah kedaluwarsa', () async {
      final store = SavedInvoiceStore();
      await store.save(_entry(_hashA, 1000, 2000)); // mati di t=2000
      await store.save(_entry(_hashB, 1500, 9000)); // hidup s/d t=9000
      final at3000 = DateTime.fromMillisecondsSinceEpoch(3000 * 1000);
      expect((await store.latestUnexpired(now: at3000))?.paymentHashHex,
          _hashB);
      final at9500 = DateTime.fromMillisecondsSinceEpoch(9500 * 1000);
      expect(await store.latestUnexpired(now: at9500), isNull);
    });
  });
}
