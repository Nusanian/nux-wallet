import 'dart:async';

import 'package:flutter/material.dart';
import '../locale_controller.dart';
import '../unit_controller.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/bolt12_service.dart';
import '../services/hold_invoice.dart';
import '../services/hold_scid_service.dart';
import '../services/lsp_service.dart';
import '../services/offline_bridge.dart';
import '../services/payment_notes.dart';
import '../services/saved_invoices.dart';
import '../utils/amount_input.dart';
import '../utils/animated_checkmark.dart';
import '../utils/coin_alert.dart';
import '../utils/bolt11_info.dart';
import '../utils/format.dart';
import '../utils/friendly_error.dart';
import '../utils/receive_watch.dart';

/// Layar Terima — buat invoice Lightning.
///
/// Alur: user isi nominal → tekan Buat Invoice → QR + invoice muncul →
/// pembayar scan → dana masuk.
///
/// Jalur pembuatan invoice dipilih dari kapasitas terima yang
/// sudah ada ("Jalur 1", keputusan NUX 30 Okt 2026): bila total
/// kapasitas terima channel yang usable mencukupi nominal, invoice
/// yang dibuat adalah invoice Bolt11 biasa lewat channel itu —
/// tanpa potongan kelahiran dan tanpa minimum JIT, jadi penerimaan
/// kecil pun bisa. Invoice JIT (pembayaran pertama sekaligus
/// melahirkan channel 0-conf dari LSP) hanya dipakai bila
/// kapasitas belum cukup, yaitu saat jalur memang harus lahir.
///
/// Invoice yang melahirkan channel punya jumlah minimum dari
/// parameter LSP (min_payment_size_msat = 1.000.000, yaitu 1.000
/// nusan), yang ditegakkan sisi klien SEBELUM invoice dibuat —
/// error node untuk pelanggaran ini generik (LiquidityRequestFailed,
/// sama seperti kegagalan likuiditas lain), jadi layar membedakan
/// kasusnya dari nominal yang diminta: pembuatan gagal + nominal
/// di bawah minimum → pesan khusus yang menjelaskan minimumnya,
/// bukan error umum "Gagal membuat invoice" (keputusan NUX
/// 30 Okt 2026 — info minimum ini wajib sampai ke pengguna).
class ReceiveScreen extends StatefulWidget {
  final LspService lspService;

  /// Jembatan offline milik aplikasi (dipasang pemiliknya):
  /// niat sesinya adalah salah satu penanda konteks Terima
  /// offline — lihat [_ReceiveScreenState._konteksOffline].
  /// Boleh kosong (uji widget), berarti tidak ada sesi.
  final OfflineBridgeService? bridge;

  /// Layanan ambil hold-SCID untuk invoice tahan (Fase 1).
  /// Null (uji widget / belum boot) berarti jalur tahan tidak
  /// dicoba: invoice biasa seperti sebelumnya. Custom LSP tetap
  /// mengoper layanan ini dengan isOfficialLsp false — layanan
  /// yang menolak tanpa bertanya ke jaringan, dan layar jatuh
  /// ke invoice biasa dengan catatan jujur.
  final HoldScidService? holdScidService;

  /// Nominal awal dari tautan dalam `elnux://terima?nominal=...`
  /// (nusan), mis. klaim airdrop: kolom nominal terisi sejak layar
  /// dibuka supaya penerima tidak mengetik sendiri. Null berarti
  /// dibuka biasa dari Beranda.
  final int? initialAmountNusan;

  const ReceiveScreen({
    super.key,
    required this.lspService,
    this.bridge,
    this.holdScidService,
    this.initialAmountNusan,
  });

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  final _amountController = TextEditingController();

  /// Kolom Catatan (opsional): teksnya menjadi deskripsi invoice
  /// (tag 'd' BOLT11) — dibaca pembayar sebelum membayar dan
  /// disimpan sebagai judul catatan pembayaran ini di riwayat.
  final _noteController = TextEditingController();
  String? _invoice;
  bool _loading = false;
  String? _error;

  /// Pilihan masa berlaku invoice (detik): 1 jam (bawaan, perilaku
  /// lama), 30 jam (di atas minimum 26 jam invoice buyer NuxP2P —
  /// gateway menolak yang lebih pendek), 2 hari.
  static const _expiryOptions = <int>[3600, 108000, 172800];

  /// Masa berlaku invoice yang akan dibuat (detik).
  int _expirySecs = 3600;

  /// Pengawasan event pembayaran masuk untuk invoice aktif.
  Timer? _eventTimer;
  int _watchGen = 0;
  bool _watching = false;

  /// Penanda layar sudah ditutup (dispose): pengawas event hanya
  /// boleh berjalan selama layar aktif — lihat receive_watch.dart.
  bool _disposed = false;
  bool _received = false;
  BigInt? _receivedMsat;

  /// Penggulir body: penerimaan mengantar layar ke atas supaya
  /// panel sukses terlihat tanpa scroll manual dari user.
  final _scrollController = ScrollController();

  /// Kunci blok perayaan penerimaan: sesudah perayaan terpicu,
  /// layar digulir sampai blok INI terlihat (ensureVisible) —
  /// bukan sekadar ke atas — supaya fokusnya tepat ke perayaan
  /// walau user sedang tergulir jauh ke bawah (mis. di panel
  /// Kode Bayar Statis) saat pembayaran masuk.
  final _celebrationKey = GlobalKey();

  /// Kunci blok QR invoice Bolt11 & blok QR Kode Bayar Statis:
  /// sasaran gulir sesudah invoice/offer selesai dibuat, supaya
  /// QR yang baru lahir langsung terlihat tanpa scroll manual
  /// (temuan NUX 4 Nov 2026: gulir momen pembuatan belum ada —
  /// yang ada hanya gulir perayaan penerimaan).
  final _invoiceKey = GlobalKey();
  final _staticKey = GlobalKey();

  /// Label/deskripsi offer statis pilihan user (kosong/null =
  /// teks bawaan bahasa aplikasi). Tersimpan di
  /// [Bolt12OfferStore]; menggantinya membuat offer dibuat
  /// ulang karena deskripsi adalah bagian dari offer.
  String? _customOfferDescription;

  /// True bila [_invoice] berasal dari simpanan lokal (invoice
  /// pending terakhir dipulihkan saat layar dibuka), bukan baru
  /// dibuat di sesi ini — ditandai dengan petunjuk di bawah QR.
  bool _restored = false;

  /// True bila invoice simpanan terakhir sengaja TIDAK dipulihkan
  /// karena jalurnya JIT (atau simpanan lama tanpa jalur):
  /// registrasi intercept JIT di LSP tidak ikut pulih, membayar
  /// invoice pulihan membuat HTLC tertahan tanpa pemicu forward.
  /// Nominalnya tetap terisi supaya user tinggal menekan Buat
  /// Invoice untuk invoice baru yang registrasinya segar.
  bool _restoredJitSkipped = false;

  /// Jalur invoice yang sedang tampil; null bila belum ada
  /// invoice. Menentukan catatan di bawah QR: invoice tahan
  /// menampilkan masa berlaku sebenarnya + keterangan penahanan,
  /// invoice biasa hasil jatuh-dari-tahan menampilkan catatan
  /// jujur bahwa perlindungan offline tidak tersedia.
  ReceiveInvoiceRoute? _invoiceRoute;

  /// Masa berlaku sebenarnya (detik) invoice yang tampil —
  /// untuk invoice tahan bisa lebih panjang dari chip pilihan
  /// (minimum 24 jam, lihat holdInvoiceExpirySecsFor), jadi yang
  /// ditampilkan angka ini, bukan chip-nya.
  int? _invoiceExpirySecs;

  /// True bila invoice biasa yang tampil lahir karena jalur
  /// tahan gagal diambil/dibuat (404/503/jaringan/custom LSP) —
  /// layar wajib jujur, bukan diam-diam menjanjikan perlindungan
  /// offline yang tidak ada.
  bool _holdFallback = false;

  /// Keadaan panel Kode Bayar Statis (offer Bolt12).
  late final Bolt12OfferService _bolt12Service =
      Bolt12OfferService(widget.lspService);
  bool _staticOpen = false;
  bool _staticLoading = false;
  String? _staticOffer;
  String? _staticError;

  /// Hasil ukur gerbang Kode Bayar Statis (lihat
  /// [staticCodeIsActive]): true = ada kapasitas terima usable
  /// sehingga kode bisa dibayar dan panel aktif; false = belum
  /// ada ruang terima sehingga panel dinonaktifkan; null =
  /// belum terukur (panel berperilaku seperti sebelumnya).
  bool? _staticActive;

  /// Ruang terima (kapasitas terima usable, msat) yang terakhir
  /// terukur — angka "Bisa diterima" di layar ini. null = belum
  /// terukur (atau konteks offline, yang tidak diukur — lihat
  /// [_probeStaticGate]). Diukur ulang di titik yang sama dengan
  /// gerbang Kode Bayar Statis, jadi angkanya selalu segar
  /// sesudah pembayaran diterima.
  BigInt? _receivableMsat;

  /// Pengukur ulang berkala ruang terima selagi layar terbuka:
  /// layar yang dibuka sebelum peer LSP tersambung mengukur 0,
  /// dan tanpa pengukuran ulang angka itu basi walau pil sudah
  /// hijau (temuan lapangan NUX 29 Des 2026).
  Timer? _receivableTimer;

  /// Invoice pending tersimpan yang belum lunas dan belum
  /// kedaluwarsa (usulan pengguna ELNUX, 1 Jan 2027): daftar
  /// untuk dituntaskan, bukan dibiarkan memakan kuota pending
  /// LSPS2 di LSP sampai kedaluwarsa. Disegarkan berkala
  /// bersama pengukuran ruang terima; yang lunas/kedaluwarsa
  /// hilang sendiri dari daftar.
  List<SavedInvoice> _pendingInvoices = const [];

  /// Catatan user per payment hash untuk baris daftar pending.
  Map<String, String> _pendingNotes = const {};

  /// Penjaga anti-tumpang-tindih penyegaran daftar pending.
  bool _refreshingPending = false;

  /// Konteks Terima offline sesi ini (dinilai segar setiap
  /// kali dibaca — tautan jembatan bisa berubah selama
  /// aplikasi terbuka): invoice dipaksa Bolt11 biasa dan Kode
  /// Bayar Statis disembunyikan. Lihat [receiveIsOfflineContext]
  /// untuk alasan lengkapnya.
  bool get _konteksOffline => receiveIsOfflineContext(
        bootedOffline: widget.lspService.isOfflineMode,
        bridgeLinked: widget.bridge?.isLinked ?? false,
      );

  @override
  void initState() {
    super.initState();
    // Nominal tautan dalam (airdrop/faucet): isi kolom dalam
    // satuan tampilan aktif dengan format yang sama seperti isian
    // pemformat, supaya parser nominal membacanya persis.
    final nominalAwal = widget.initialAmountNusan;
    if (nominalAwal != null && nominalAwal > 0) {
      _amountController.text = formatAmountNumber(
        BigInt.from(nominalAwal) * BigInt.from(1000),
        UnitController.unit.value,
        locale: LocaleController.locale.value.languageCode,
      );
    }
    // Pengawas event bersenjata sejak layar dibuka (bukan hanya
    // sesudah ada invoice/panel statis): pembayaran offer yang
    // tiba kapan pun selama user di layar ini harus terayakan.
    _syncWatcher();
    _restoreLastInvoice();
    // Sesudah frame pertama: context.l10n belum boleh dibaca di
    // initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefetchStaticOffer();
      _probeStaticGate();
      _refreshPendingInvoices();
      _receivableTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) {
          _probeStaticGate();
          // Daftar pending ikut disegarkan: invoice yang baru
          // lunas/kedaluwarsa harus hilang seketika, bukan
          // ditawarkan lagi sebagai QR yang bisa dibayar dobel.
          _refreshPendingInvoices();
        },
      );
    });
  }

  /// Panaskan offer statis tanpa memblokir layar: bila simpanan
  /// ada (atau node sudah tersambung dan offer bisa dibuat), panel
  /// Kode Bayar Statis langsung siap saat dibuka. Hasil "belum ada
  /// peer" dan kegagalan ditelan diam-diam di sini — usaha yang
  /// sesungguhnya (dengan pesan ke user) terjadi saat panel dibuka,
  /// dan saat itu node mungkin sudah tersambung.
  /// Deskripsi offer yang berlaku: label kustom user bila
  /// dipasang, selain itu teks bawaan bahasa aplikasi.
  ///
  /// Ini cermin TAMPILAN (baris label di panel). Deskripsi yang
  /// benar-benar dipakai untuk offer diputuskan Bolt12OfferService
  /// langsung dari simpanan label — state ini bisa tertinggal
  /// (mis. panel dibuka sebelum muatan label selesai) dan tidak
  /// boleh menjadi wewenang atas offer yang berlaku.
  String get _offerDescription =>
      _customOfferDescription ?? context.l10n.staticOfferDescription;

  Future<void> _prefetchStaticOffer() async {
    // Konteks offline: panel Kode Bayar Statis disembunyikan,
    // jadi offer tidak disiapkan — pembuatannya juga menuntut
    // peer LSP yang memang tidak terjangkau dalam konteks ini.
    if (_konteksOffline) return;
    // Label kustom dimuat ke state untuk cermin tampilan;
    // offer-nya sendiri diputuskan service dari simpanan.
    _customOfferDescription =
        await Bolt12OfferStore().loadCustomDescription();
    if (!mounted) return;
    final result = await _bolt12Service.ensureOffer(
        defaultDescription: context.l10n.staticOfferDescription);
    if (result.outcome == StaticOfferOutcome.ready && mounted) {
      setState(() => _staticOffer = result.offer);
    }
  }

  /// Ukur gerbang Kode Bayar Statis dari kapasitas terima saat
  /// ini (lihat [staticCodeIsActive]). Dipanggil saat layar
  /// dibuka, saat panel dibuka, dan sesudah pembayaran diterima
  /// di layar ini — pembayaran pertama yang melahirkan channel
  /// mengubah hasil ukurnya, dan panel harus menyala tanpa user
  /// keluar-masuk layar.
  ///
  /// Pengukuran yang sama mengisi [_receivableMsat] — angka
  /// "Bisa diterima" di atas kolom nominal. Satu bacaan untuk
  /// dua keperluan, supaya gerbang dan angka tampilan tidak
  /// pernah berselisih.
  ///
  /// Kegagalan baca TIDAK mengunci panel: kesalahan sesaat node
  /// tidak boleh mematikan kode yang sebenarnya bisa dibayar.
  /// Hasil ukur dibiarkan apa adanya (null = belum terukur =
  /// perilaku lama), dan kegagalan nyata pembuatan offer tetap
  /// tampil lewat jalurnya sendiri.
  Future<void> _probeStaticGate() async {
    if (_konteksOffline) return;
    try {
      final cap =
          await widget.lspService.largestUsableInboundCapacityMsat();
      if (!mounted) return;
      setState(() {
        _staticActive =
            staticCodeIsActive(usableInboundCapacityMsat: cap);
        _receivableMsat = cap;
      });
      // Panel sedang terbuka dan gerbang baru saja menyala:
      // siapkan offer-nya sekarang juga.
      if (_staticOpen &&
          _staticActive == true &&
          _staticOffer == null &&
          !_staticLoading) {
        _loadStaticOffer();
      }
    } catch (_) {
      // Abaikan — lihat penjelasan di atas.
    }
  }

  /// Buka/tutup panel Kode Bayar Statis. Saat dibuka dan offer
  /// belum tersedia, pembuatan dicoba (lagi) — inilah titik coba
  /// ulang alami sesudah node tersambung ke LSP.
  ///
  /// Pembayaran offer masuk lewat Event_PaymentReceived yang sama
  /// seperti invoice Bolt11 (handler PaymentClaimed di ldk-node
  /// menerbitkan event itu untuk semua PaymentPurpose, termasuk
  /// Bolt12OfferPayment). Pengawas event layar ini bersenjata
  /// selama layar aktif — membuka/menutup panel tidak lagi
  /// menyalakan/mematikannya — jadi panel sukses tampil untuk
  /// pembayaran ke kode statis baik QR-nya sedang ditampilkan
  /// maupun tidak, bukan cuma suara + getar dari detektor
  /// dashboard (temuan lapangan NUX 3 Nov 2026).
  void _toggleStaticCode() {
    setState(() => _staticOpen = !_staticOpen);
    if (_staticOpen) _probeStaticGate();
    if (_staticOpen &&
        _staticActive != false &&
        _staticOffer == null &&
        !_staticLoading) {
      _loadStaticOffer();
    } else if (_staticOpen &&
        _staticActive != false &&
        _staticOffer != null) {
      // Panel dibuka dengan offer sudah siap: gulir ke QR-nya.
      _scrollToKey(_staticKey);
    }
    _syncWatcher();
  }

  Future<void> _loadStaticOffer() async {
    final defaultDescription = context.l10n.staticOfferDescription;
    // Segarkan cermin label dari simpanan supaya baris label di
    // panel sama dengan yang service pakai untuk offer — jalur
    // buka panel ini bisa berjalan sebelum prefetch sempat
    // memuat label ke state.
    _customOfferDescription =
        await Bolt12OfferStore().loadCustomDescription();
    if (!mounted) return;
    setState(() {
      _staticLoading = true;
      _staticError = null;
    });
    final result = await _bolt12Service.ensureOffer(
        defaultDescription: defaultDescription);
    if (!mounted) return;
    setState(() {
      _staticLoading = false;
      switch (result.outcome) {
        case StaticOfferOutcome.ready:
          _staticOffer = result.offer;
          _staticError = null;
        case StaticOfferOutcome.needsPeer:
          _staticError = context.l10n.staticCodeNeedsConnection;
        case StaticOfferOutcome.failed:
          _staticError = context.l10n.staticCodeFailed;
      }
    });
    // Offer baru tampil: gulir ke QR-nya (permintaan NUX —
    // sesudah Create Static layar mengantar ke kodenya).
    if (result.outcome == StaticOfferOutcome.ready) {
      _scrollToKey(_staticKey);
    }
  }

  /// Ubah label (deskripsi) offer statis: dialog teks; simpan
  /// memasang label kustom (kosong = kembali ke bawaan),
  /// membuang offer tersimpan, lalu offer dibuat ulang dengan
  /// label baru — kode bayar yang beredar berganti, jadi
  /// bagikan ulang kode barunya sesudah mengganti label.
  Future<void> _editOfferLabel() async {
    final controller = TextEditingController(
      text: _customOfferDescription ?? '',
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.palette.card,
        title: Text(ctx.l10n.staticCodeLabelTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 100,
              decoration: InputDecoration(
                hintText: ctx.l10n.staticOfferDescription,
                filled: true,
                fillColor: ctx.palette.cardAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ctx.l10n.staticCodeLabelHint,
              style: TextStyle(fontSize: 12, color: ctx.palette.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(ctx.l10n.storeSettingsSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    final trimmed = saved.trim();
    final store = Bolt12OfferStore();
    await store.saveCustomDescription(trimmed.isEmpty ? null : trimmed);
    await store.clearOffer();
    if (!mounted) return;
    setState(() {
      _customOfferDescription = trimmed.isEmpty ? null : trimmed;
      _staticOffer = null;
      _staticError = null;
    });
    _loadStaticOffer();
  }

  /// Segarkan daftar invoice pending dari simpanan lokal,
  /// direkonsiliasi dengan catatan pembayaran node: yang sudah
  /// lunas dibuang dari simpanan dan daftar (penanda lunas
  /// seketika — QR invoice lunas tidak boleh ditawarkan lagi),
  /// yang kedaluwarsa disaring. Gagal membaca catatan node
  /// tidak mengosongkan daftar: saringan kedaluwarsa/jalur
  /// tetap berjalan, status lunas menyusul di segaran berikut.
  Future<void> _refreshPendingInvoices() async {
    if (_refreshingPending) return;
    _refreshingPending = true;
    try {
      final store = SavedInvoiceStore();
      final saved = await store.load();
      var paid = const <String>{};
      try {
        final payments = await widget.lspService.listPayments();
        paid = {
          for (final e in saved)
            if (invoiceAlreadyPaid(payments, e.paymentHashHex))
              e.paymentHashHex,
        };
        for (final hash in paid) {
          await store.removeByHash(hash);
        }
      } catch (_) {
        // Abaikan — lihat penjelasan di atas.
      }
      final holdRecords = await HoldInvoiceStore().loadAll();
      final notes = await PaymentNoteStore().loadAll();
      if (!mounted) return;
      setState(() {
        _pendingInvoices = filterPendingInvoices(
          saved,
          paidHashes: paid,
          holdHashes: holdRecords.keys.toSet(),
        );
        _pendingNotes = notes;
      });
    } finally {
      _refreshingPending = false;
    }
  }

  /// Tampilkan QR satu invoice pending untuk dituntaskan.
  /// Status lunas dicek ulang tepat sebelum tampil: pembayaran
  /// bisa saja tiba sesudah segaran daftar terakhir, dan QR
  /// invoice yang sudah lunas tidak boleh ditawarkan lagi.
  Future<void> _showPendingInvoice(SavedInvoice saved) async {
    try {
      final payments = await widget.lspService.listPayments();
      if (invoiceAlreadyPaid(payments, saved.paymentHashHex)) {
        await SavedInvoiceStore().removeByHash(saved.paymentHashHex);
        await _refreshPendingInvoices();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.receivePendingAlreadyPaid)),
        );
        return;
      }
    } catch (_) {
      // Gagal cek sesaat: tampilkan seperti daftar terakhir.
    }
    if (!mounted || saved.isExpiredAt(DateTime.now())) {
      _refreshPendingInvoices();
      return;
    }
    final holdRecords = await HoldInvoiceStore().loadAll();
    if (!mounted) return;
    final isHold = holdRecords.containsKey(saved.paymentHashHex);
    setState(() {
      _received = false;
      _receivedMsat = null;
      _invoice = saved.invoice;
      _restored = true;
      _restoredJitSkipped = false;
      _invoiceRoute = isHold
          ? ReceiveInvoiceRoute.hold
          : saved.route == 'jit'
              ? ReceiveInvoiceRoute.jit
              : ReceiveInvoiceRoute.regular;
      _invoiceExpirySecs =
          saved.expiresAt.difference(saved.createdAt).inSeconds;
      _holdFallback = false;
      _amountController.text = formatAmountNumber(
          saved.amountMsat, UnitController.unit.value,
          locale: LocaleController.locale.value.languageCode);
      _noteController.text = _pendingNotes[saved.paymentHashHex] ?? '';
    });
    _syncWatcher();
    _scrollToKey(_invoiceKey);
  }

  /// Label sisa masa berlaku satu invoice pending, mis.
  /// "1 jam 5 menit" / "12 menit" (bahasa mengikuti aplikasi
  /// lewat chip masa berlaku yang sudah ada).
  String _pendingRemainingLabel(SavedInvoice saved) {
    final left = saved.expiresAt.difference(DateTime.now());
    final hours = left.inHours;
    final minutes = left.inMinutes.remainder(60);
    final id = LocaleController.locale.value.languageCode == 'id';
    final duration = hours > 0
        ? (id ? '$hours jam $minutes menit' : '${hours}h ${minutes}m')
        : (id ? '${left.inMinutes} menit' : '${left.inMinutes}m');
    return context.l10n.receivePendingRemaining(duration);
  }

  /// Pulihkan invoice pending terakhir yang belum kedaluwarsa dari
  /// simpanan lokal, supaya user yang aplikasinya sempat tertutup
  /// tidak kehilangan invoice yang sudah ia bagikan. Invoice yang
  /// dipulihkan diawasi event pembayarannya sama seperti invoice
  /// yang baru dibuat.
  ///
  /// Sebelum dipulihkan, simpanan direkonsiliasi dulu dengan
  /// catatan pembayaran node: pembayaran invoice ini bisa saja
  /// tiba saat pengguna berada di layar lain, sehingga penghapusan
  /// simpanan oleh pengawas event di layar ini (satu-satunya pemicu
  /// penghapusan) tidak sempat berjalan. Bila node sudah
  /// mencatatnya lunas, simpanan itu basi — buang dan lanjut ke
  /// simpanan berikutnya, jangan pulihkan sebagai "belum dibayar"
  /// (Riwayat, yang membaca catatan yang sama, sudah menampilkan
  /// pembayaran itu sebagai diterima). Gagal membaca catatan (node
  /// sesaat tidak siap) TIDAK membuang apa pun: jatuh ke perilaku
  /// lama, supaya simpanan yang sah tidak hilang hanya karena
  /// baca status gagal sesaat.
  Future<void> _restoreLastInvoice() async {
    // Dibuka dari tautan dalam bernominal (airdrop): niat user
    // adalah invoice baru sebesar nominal tautan — invoice lama
    // tidak dipulihkan menimpanya.
    if (widget.initialAmountNusan != null) return;
    final store = SavedInvoiceStore();
    var saved = await store.latestUnexpired();
    if (saved == null || !mounted || _invoice != null) return;
    try {
      final payments = await widget.lspService.listPayments();
      while (saved != null &&
          invoiceAlreadyPaid(payments, saved.paymentHashHex)) {
        await store.removeByHash(saved.paymentHashHex);
        saved = await store.latestUnexpired();
      }
    } catch (_) {
      // Abaikan — pulihkan apa adanya seperti perilaku lama.
    }
    if (saved == null || !mounted || _invoice != null) return;
    final restored = saved;
    // Invoice pulihan yang tercatat sebagai invoice tahan tetap
    // menampilkan masa berlaku + keterangan penahanannya: catatan
    // lokal per payment hash yang sama dengan penanda riwayat.
    final holdRecords = await HoldInvoiceStore().loadAll();
    if (!mounted || _invoice != null) return;
    final isHold = holdRecords.containsKey(restored.paymentHashHex);
    if (!restored.restorable(isHoldRecorded: isHold)) {
      // Invoice JIT/simpanan lama tanpa jalur: jangan tampilkan
      // sebagai QR yang bisa dibayar (lihat SavedInvoice.route).
      // Simpanannya sendiri tidak dihapus — string-nya masih
      // bahan detail Riwayat. Nominal terisi, user buat baru.
      setState(() {
        _restoredJitSkipped = true;
        _amountController.text = formatAmountNumber(
            restored.amountMsat, UnitController.unit.value,
            locale: LocaleController.locale.value.languageCode);
      });
      return;
    }
    setState(() {
      _invoice = restored.invoice;
      _restored = true;
      _invoiceRoute = isHold
          ? ReceiveInvoiceRoute.hold
          : restored.route == 'jit'
              ? ReceiveInvoiceRoute.jit
              : ReceiveInvoiceRoute.regular;
      _invoiceExpirySecs =
          restored.expiresAt.difference(restored.createdAt).inSeconds;
      _holdFallback = false;
      // Kolom nominal terisi dalam satuan tampilan aktif, dengan
      // format yang sama seperti yang dihasilkan pemformat isian.
      _amountController.text = formatAmountNumber(
          restored.amountMsat, UnitController.unit.value,
          locale: LocaleController.locale.value.languageCode);
    });
    _syncWatcher();
  }

  @override
  void dispose() {
    _disposed = true;
    _receivableTimer?.cancel();
    _stopWatching();
    _amountController.dispose();
    _noteController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Label chip untuk satu pilihan masa berlaku (detik).
  String _expiryLabel(int seconds) {
    final l10n = context.l10n;
    if (seconds == 86400) return l10n.receiveExpiry24h;
    if (seconds == 108000) return l10n.receiveExpiry30h;
    if (seconds == 172800) return l10n.receiveExpiry48h;
    return l10n.receiveExpiry1h;
  }

  Future<void> _createInvoice() async {
    // Kolom nominal diketik dalam satuan tampilan aktif (saklar
    // Profil): parse eksak ke msat oleh parser terpusat — tanpa
    // floating point, presisi melewati batas satuan ditolak.
    final unit = UnitController.unit.value;
    final locale = LocaleController.locale.value.languageCode;
    final amountMsat = parseAmountInputToMsat(
        _amountController.text, unit,
        locale: locale);
    if (amountMsat == null) {
      setState(() => _error = context.l10n.invalidAmount);
      return;
    }

    _stopWatching();
    setState(() {
      _loading = true;
      _error = null;
      _invoice = null;
      _received = false;
      _receivedMsat = null;
      _restored = false;
      _restoredJitSkipped = false;
      _invoiceRoute = null;
      _invoiceExpirySecs = null;
      _holdFallback = false;
    });

    // Catatan user (bila diisi) menjadi deskripsi invoice;
    // kosong → teks bawaan "Terima {amount}" seperti sebelumnya.
    final note = _noteController.text.trim();
    final description = resolveInvoiceDescription(
        note: note,
        fallback: context.l10n.receiveInvoiceDesc(
            formatAmountWithUnit(amountMsat, unit, locale: locale)));

    // Pilih jalur dari kapasitas terima yang sudah ada. Gagal
    // membaca kapasitas (node sesaat tidak siap) tidak boleh
    // menggagalkan pembuatan invoice: pilihannya jatuh ke JIT —
    // perilaku lama yang sudah terbukti.
    //
    // Konteks offline dikecualikan dari pemilihan itu: jalurnya
    // selalu invoice biasa. JIT mustahil lahir (LSP tidak
    // terjangkau), dan kapasitas channel LSP tidak bisa dipakai
    // pembayar di sebelah — yang berlaku hanya channel langsung.
    // Invoice tahan juga tidak berlaku offline: route hint-nya
    // menunjuk LSP yang memang tidak terjangkau di konteks itu.
    var route = ReceiveInvoiceRoute.jit;
    HoldScidInfo? holdInfo;
    var holdFallback = false;
    if (_konteksOffline) {
      route = ReceiveInvoiceRoute.regular;
    } else {
      try {
        final inbound =
            await widget.lspService.largestUsableInboundCapacityMsat();
        route = chooseReceiveInvoiceRoute(
          amountMsat: amountMsat,
          usableInboundCapacityMsat: inbound,
        );
      } catch (_) {
        route = ReceiveInvoiceRoute.jit;
      }
      // Ruang cukup: jalur bawaan sekarang invoice TAHAN
      // hold-SCID (keputusan NUX 13 Des 2026 malam) supaya
      // pembayaran tetap bisa masuk walau aplikasi tertutup.
      // Hold-SCID diambil segar tiap membuat invoice. Gagal
      // ambil (404 belum terdaftar/503 LSP tak terjangkau/
      // jaringan/custom LSP) TIDAK menggagalkan terima: jatuh
      // ke invoice biasa seperti sebelumnya, dengan catatan
      // jujur di bawah QR — layar tidak menjanjikan perlindungan
      // offline yang tidak ada. Ruang kurang tetap JIT (fee
      // 0,5% hanya di sana) dan tidak mencoba jalur tahan.
      if (route == ReceiveInvoiceRoute.regular &&
          widget.holdScidService != null) {
        try {
          final nodeId = await widget.lspService.ownNodeId();
          final result = await widget.holdScidService!.fetchHoldScid(nodeId);
          holdInfo = result.info;
          if (holdInfo == null) {
            holdFallback = true;
            debugPrint(
              '[terima] hold-SCID tidak tersedia '
              '(${result.errorCode}) — invoice biasa dibuat',
            );
          }
        } catch (e) {
          holdFallback = true;
          debugPrint(
            '[terima] ambil hold-SCID gagal: $e '
            '— invoice biasa dibuat',
          );
        }
        route = chooseReceiveInvoiceRoute(
          amountMsat: amountMsat,
          // Ruang sudah terbukti cukup di atas; yang dinilai di
          // sini hanya ketersediaan SCID-nya.
          usableInboundCapacityMsat: amountMsat,
          holdScidAvailable: holdInfo != null,
        );
      }
    }

    // Masa berlaku invoice tahan minimum 24 jam (pilihan lebih
    // panjang dipertahankan); jalur lain persis chip pilihan.
    var expirySecs = route == ReceiveInvoiceRoute.hold
        ? holdInvoiceExpirySecsFor(_expirySecs)
        : _expirySecs;

    try {
      String invoice;
      if (route == ReceiveInvoiceRoute.hold) {
        try {
          invoice = await widget.lspService.createHoldInvoice(
            amountMsat: amountMsat,
            description: description,
            expirySecs: expirySecs,
            holdScid: holdInfo!.holdScid,
            lspNodeId: holdInfo.lspNodeId,
            cltvDelta: holdInfo.cltvDelta,
            feeBaseMsat: holdInfo.feeBaseMsat,
            feePropMillionths: holdInfo.feePropMillionths,
          );
        } catch (e) {
          // SCID segar pun bisa basi di antara ambil dan buat
          // (register ulang) — terima tidak boleh gagal karenanya:
          // jatuh ke invoice biasa dengan masa berlaku pilihan
          // user dan catatan jujur yang sama.
          debugPrint(
            '[terima] buat invoice tahan gagal: $e '
            '— jatuh ke invoice biasa',
          );
          route = ReceiveInvoiceRoute.regular;
          holdFallback = true;
          expirySecs = _expirySecs;
          invoice = await widget.lspService.createRegularInvoice(
            amountMsat: amountMsat,
            description: description,
            expirySecs: expirySecs,
          );
        }
      } else if (route == ReceiveInvoiceRoute.regular) {
        invoice = await widget.lspService.createRegularInvoice(
          amountMsat: amountMsat,
          description: description,
          expirySecs: expirySecs,
        );
      } else {
        // Pakai ulang invoice JIT yang masih berlaku untuk
        // nominal sama (1 Jan 2027): tiap invoice JIT baru
        // memakan kuota pending LSPS2 per peer di LSP selama
        // opening-fee berlaku, jadi membuat baru berulang
        // untuk klaim yang sama akhirnya ditolak LSP.
        // Invoice tersimpan yang belum kedaluwarsa dan belum
        // lunas ditampilkan lagi apa adanya.
        SavedInvoice? reuse;
        try {
          final payments = await widget.lspService.listPayments();
          final paid = <String>{
            for (final pay in payments)
              if (pay.direction == PaymentDirection.inbound &&
                  pay.status == PaymentStatus.succeeded)
                ...[
                  if (pay.kind is PaymentKind_Bolt11)
                    paymentHashHex((pay.kind as PaymentKind_Bolt11).hash),
                  if (pay.kind is PaymentKind_Bolt11Jit)
                    paymentHashHex((pay.kind as PaymentKind_Bolt11Jit).hash),
                ],
          };
          reuse = await SavedInvoiceStore().reusableJitInvoice(
            amountMsat: amountMsat,
            paidHashes: paid,
          );
        } catch (_) {
          reuse = null; // gagal baca: buat baru seperti lama
        }
        if (reuse != null) {
          invoice = reuse.invoice;
          expirySecs =
              reuse.expiresAt.difference(reuse.createdAt).inSeconds;
        } else {
          invoice = await widget.lspService.createJitInvoice(
            amountMsat: amountMsat,
            description: description,
            expirySecs: expirySecs,
          );
        }
      }
      setState(() {
        _invoice = invoice;
        _invoiceRoute = route;
        _invoiceExpirySecs = expirySecs;
        _holdFallback = holdFallback;
      });
      // Invoice baru lahir: sembunyikan keyboard supaya blok QR
      // terlihat penuh tanpa tertutup keyboard, lalu gulir ke
      // blok QR-nya supaya user langsung melihat kode yang harus
      // dibagikan.
      FocusScope.of(context).unfocus();
      _scrollToKey(_invoiceKey);
      // Simpan invoice di HP (string + hash + kedaluwarsa) supaya
      // tetap bisa dilihat/disalin kembali dari Riwayat atau saat
      // aplikasi dibuka lagi, selama belum kedaluwarsa. Catatan
      // node sendiri tidak menyimpan string invoice. Kegagalan
      // parse/simpan tidak menggagalkan invoice yang sudah jadi.
      final info = parseBolt11Info(invoice);
      if (info != null) {
        await SavedInvoiceStore().save(SavedInvoice(
          invoice: invoice,
          paymentHashHex: info.paymentHashHex,
          amountMsat: amountMsat,
          createdAt: DateTime.now(),
          expiresAt: info.expiresAt.toLocal(),
          route: route.name,
        ));
        // Catatan user ditautkan ke hash invoice ini: catatan
        // pembayaran node tidak membawa deskripsi, jadi tanpa
        // simpanan ini riwayat penerimaan tidak bisa berjudul
        // catatannya sendiri.
        if (note.isNotEmpty) {
          await PaymentNoteStore().save(info.paymentHashHex, note);
        }
        // Invoice tahan dicatat lokal per payment hash: catatan
        // node berjenis Bolt11 biasa, jadi hanya simpanan ini
        // yang bisa membuktikan pembayaran ini invoice tahan —
        // bahan penanda "sempat tertahan" di riwayat (lihat
        // hold_invoice.dart) dan keterangan invoice pulihan.
        if (route == ReceiveInvoiceRoute.hold) {
          await HoldInvoiceStore().save(
            info.paymentHashHex,
            DateTime.now().millisecondsSinceEpoch ~/ 1000,
          );
        }
      }
      _syncWatcher();
      // Invoice yang baru lahir langsung masuk daftar pending.
      _refreshPendingInvoices();
    } catch (e) {
      // Di bawah minimum kelahiran (1.000 nusan = 1.000.000 msat,
      // parameter LSP) invoice JIT memang tidak bisa dibuat —
      // sampaikan alasannya dengan jelas, bukan error umum. Pesan
      // minimum ini khusus kegagalan di jalur JIT: kegagalan jalur
      // biasa (kapasitas sebenarnya cukup) sebabnya lain, jadi
      // tetap pesan umum walau nominalnya di bawah 1.000.
      // Kegagalan lain pada nominal berapa pun tetap pesan biasa.
      setState(() => _error = route == ReceiveInvoiceRoute.jit &&
              amountMsat < BigInt.from(1000000)
          ? context.l10n.receiveJitMinimumNote
          : friendlyError(e,
              fallback: context.l10n.createInvoiceFailed,
              l10n: context.l10n));
    } finally {
      setState(() => _loading = false);
      // Pembuatan gagal dengan panel statis masih terbuka:
      // pengawas offer harus hidup lagi (di awal pembuatan ia
      // dimatikan supaya antrean bersih untuk invoice baru).
      _syncWatcher();
    }
  }

  /// Selaraskan pengawas event dengan keadaan layar: pengawas
  /// berjalan selama layar aktif dan berhenti sesudah layar
  /// ditutup — keputusan murninya di [receiveWatcherShouldRun].
  /// Aman dipanggil berulang: pengawas yang sudah sesuai keadaan
  /// tidak diutak-atik, jadi tidak ada timer ganda dan tidak ada
  /// kuras antrean berulang.
  void _syncWatcher() {
    final shouldRun = receiveWatcherShouldRun(screenActive: !_disposed);
    if (shouldRun && !_watching) {
      _startWatching();
    } else if (!shouldRun && _watching) {
      _stopWatching();
    }
  }

  void _stopWatching() {
    _eventTimer?.cancel();
    _eventTimer = null;
    _watchGen++;
    _watching = false;
  }

  /// Tunggu pembayaran lewat antrean event node
  /// (Event.paymentReceived dari binding LDK). Satu event yang
  /// sama melayani invoice Bolt11 dan offer Bolt12: di ldk-node,
  /// PaymentReceived diterbitkan dari handler PaymentClaimed untuk
  /// semua PaymentPurpose, termasuk Bolt12OfferPayment.
  ///
  /// Antrean event lebih dulu dikuras: event adalah antrean bersama
  /// satu node, jadi PaymentReceived milik pembayaran lama yang belum
  /// sempat dibaca tidak boleh memicu status sukses palsu di sini.
  Future<void> _startWatching() async {
    _eventTimer?.cancel();
    final gen = ++_watchGen;
    _watching = true;
    await _drainEvents();
    if (!mounted || gen != _watchGen) return;
    _eventTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _pollEvents(gen),
    );
  }

  Future<void> _drainEvents() async {
    try {
      for (var i = 0; i < 100; i++) {
        final e = await widget.lspService.pollNextEvent();
        if (e == null) break;
      }
    } catch (_) {
      // Node belum siap — abaikan, polling berikutnya yang bekerja.
    }
  }

  Future<void> _pollEvents(int gen) async {
    if (!mounted || gen != _watchGen) return;
    try {
      // Sekali tick, baca sampai 20 event: pembukaan channel JIT
      // menghasilkan beberapa event sebelum PaymentReceived.
      // Pengawas SENGAJA tetap membaca selama panel sukses tampil:
      // pembayaran berikutnya yang tiba di tengah perayaan harus
      // tertangkap dan menggantikan panel (lihat _handleReceived).
      for (var i = 0; i < 20; i++) {
        final e = await widget.lspService.pollNextEvent();
        if (e == null) break;
        if (e is Event_PaymentReceived) {
          _handleReceived(e, gen);
          return;
        }
      }
    } catch (_) {
      // Gagal baca sesaat — coba lagi di tick berikut.
    }
  }

  /// Satu pembayaran sungguhan tiba (invoice Bolt11 maupun offer
  /// Bolt12 — cabang ini buta-jenis; untuk offer [_invoice] memang
  /// null sehingga pembersihan simpanan terlewati dengan aman).
  ///
  /// Panel sukses tampil dengan nominal penerimaan INI dan layar
  /// digulir sampai panel terlihat. Panel TIDAK menutup sendiri:
  /// user menutupnya dengan tombol Selesai (keputusan NUX
  /// 4 Nov 2026 — perayaan yang menutup otomatis bisa hilang
  /// sebelum sempat dibaca). Penerimaan lain yang tiba selama
  /// panel tampil menggantikan nominal panel, jadi tidak ada
  /// penerimaan yang hilang diam-diam. Pengawas TIDAK dimatikan
  /// di sini — ia terus membaca selama layar aktif.
  void _handleReceived(Event_PaymentReceived e, int gen) {
    // Rayakan di sini juga (bunyi + getar), bersamaan dengan
    // tanda centang: pengawas event layar ini adalah pemicu
    // tercepat dan pasti untuk pembayaran yang sedang ditunggu,
    // sedangkan deteksi polling dashboard bisa datang beberapa
    // detik sesudahnya. CoinAlert menahan perayaan ganda untuk
    // penerimaan yang sama.
    CoinAlert.play();
    // Invoice ini sudah lunas: hapus dari simpanan supaya
    // tidak dipulihkan lagi sebagai pending di sesi berikut.
    final currentInvoice = _invoice;
    if (currentInvoice != null) {
      final info = parseBolt11Info(currentInvoice);
      if (info != null) {
        SavedInvoiceStore().removeByHash(info.paymentHashHex);
      }
    }
    if (!mounted || gen != _watchGen) return;
    setState(() {
      _received = true;
      _receivedMsat = e.amountMsat;
      // Layar kembali bersih untuk penerimaan berikutnya
      // (keputusan NUX 2 Nov 2026): invoice yang sudah
      // lunas dibersihkan — panel sukses di bawah sudah
      // menggantikannya — dan kolom jumlah dikosongkan;
      // sebelumnya nominal invoice yang lunas tetap
      // tertinggal di kolom.
      _invoice = null;
      _restored = false;
      _invoiceRoute = null;
      _invoiceExpirySecs = null;
      _holdFallback = false;
      _amountController.clear();
      _noteController.clear();
    });
    _scrollToCelebration();
    // Invoice yang lunas hilang dari daftar pending seketika.
    _refreshPendingInvoices();
    // Pembayaran ini bisa saja yang melahirkan channel pertama:
    // ukur ulang gerbang Kode Bayar Statis.
    _probeStaticGate();
    _syncWatcher();
  }

  /// Tombol Selesai pada panel sukses: reset panel supaya layar
  /// siap menerima pembayaran berikutnya tanpa user keluar
  /// halaman, lalu selaraskan pengawas — ia tetap berjalan selama
  /// layar aktif (offer memang untuk dibayar berulang, dan
  /// pembayaran berikutnya bisa tiba kapan saja).
  void _finishCelebration() {
    if (!mounted) return;
    setState(() {
      _received = false;
      _receivedMsat = null;
    });
    _scrollToTop();
    _syncWatcher();
  }

  /// Gulir halus sampai blok perayaan terlihat di layar.
  /// Dipanggil sesudah perayaan terpicu & frame ter-render:
  /// ensureVisible mengantar tepat ke blok perayaan (fokusnya
  /// perayaan itu sendiri). Blok belum terpasang (sangat jarang)
  /// → jatuh ke gulir ke atas seperti perilaku lama.
  void _scrollToCelebration() => _scrollToKey(_celebrationKey,
      fallbackToTop: true);

  /// Gulir halus sampai blok berkunci [key] terlihat — dipakai
  /// perayaan (sesudah pembayaran tiba) dan blok QR invoice /
  /// offer statis (sesudah keduanya selesai dibuat).
  void _scrollToKey(GlobalKey key, {bool fallbackToTop = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final targetContext = key.currentContext;
      if (targetContext != null) {
        Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          alignment: 0.1,
        );
      } else if (fallbackToTop) {
        _scrollToTop();
      }
    });
  }

  /// Gulir halus ke atas: panel sukses dirender dekat atas kolom,
  /// sedangkan pemicu penerimaan (panel offer) ada di bawah —
  /// tanpa ini user harus scroll manual untuk melihatnya.
  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.receiveTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info JIT
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Text('\u26A1', style: TextStyle(fontSize: 24)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.l10n.jitInfo,
                      style: TextStyle(fontSize: 13, color: context.palette.label),
                    ),
                  ),
                ],
              ),
            ),
            // Label Mode Offline (fleksibel): tampil hanya bila
            // sesi jembatan offline sedang aktif — tertaut maupun
            // sedang mencari. Tanpa sesi, layar ini bersih seperti
            // biasa. Dua kalimat: tertaut = invoice lewat jalur
            // langsung; mencari = invoice normal, sesi bisa
            // dimatikan bila tidak dipakai.
            if (widget.bridge?.sessionActive == true) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  widget.bridge?.isLinked == true
                      ? context.l10n.receiveOfflineActiveLinked
                      : context.l10n.receiveOfflineActiveSearching,
                  style:
                      TextStyle(fontSize: 13, color: context.palette.label),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            const SizedBox(height: 20),
            // Amount input
            Text(context.l10n.amountLabel,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              inputFormatters: [
                AmountInputFormatter(
                  thousandsSep:
                      context.l10n.localeName == 'en' ? ',' : '.',
                  decimalSep: context.l10n.localeName == 'en' ? '.' : ',',
                ),
              ],
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(
                  fontSize: 32, fontWeight: FontWeight.w800),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: TextStyle(
                    color: context.palette.hint),
                filled: true,
                fillColor: context.palette.cardAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                suffixText: context.displayUnit.label,
                suffixStyle: TextStyle(
                    fontSize: 16,
                    color: context.palette.muted,
                    fontWeight: FontWeight.w600),
              ),
            ),
            // Konversi ke satuan lawan dari nominal yang diketik —
            // tampil hanya bila isian terbaca sebagai nominal sah.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _amountController,
              builder: (context, value, _) {
                final parsed = parseAmountInputToMsat(value.text,
                    UnitController.unit.value,
                    locale: LocaleController.locale.value.languageCode);
                if (parsed == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.formatWalletConversion(parsed),
                    style: TextStyle(
                        fontSize: 13, color: context.palette.muted),
                  ),
                );
              },
            ),
            // Baris "Bisa diterima" — cerminan "Bisa dikirim" di
            // layar Kirim: ruang terima usable saat ini, supaya
            // user awam melihat batasnya sebelum membuat invoice
            // (kasus 3 Des 2026: invoice 15.000 dibuat padahal
            // ruang tinggal ~7.000, lalu pembayaran gagal di LSP
            // tanpa penjelasan). Hanya konteks online: di konteks
            // offline yang berlaku hanya channel langsung dan
            // angka total ini menyesatkan.
            if (_receivableMsat != null && !_konteksOffline) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.receivableLine(
                    context.formatWalletAmount(_receivableMsat!)),
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.label),
              ),
            ],
            // Peringatan sebelum invoice dibuat: nominal yang
            // melebihi ruang terima. Online, invoice tetap bisa
            // dibuat — jalurnya jatuh ke JIT (jalur baru, biaya
            // 0,5%) — kecuali di bawah minimum kelahiran 1.000
            // nusan, yang tidak bisa dibuatkan jalur baru.
            // Kotak amber yang sama dengan penjaga invoice
            // sendiri di layar Kirim.
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _amountController,
              builder: (context, value, _) {
                if (_konteksOffline) return const SizedBox.shrink();
                final parsed = parseAmountInputToMsat(value.text,
                    UnitController.unit.value,
                    locale: LocaleController.locale.value.languageCode);
                if (parsed == null ||
                    !receiveExceedsReceivable(
                      amountMsat: parsed,
                      receivableMsat: _receivableMsat,
                    )) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      parsed < BigInt.from(1000000)
                          ? context.l10n.receiveExceedsReceivableSmall(
                              context.formatWalletAmount(_receivableMsat!))
                          : context.l10n.receiveExceedsReceivable(
                              context.formatWalletAmount(_receivableMsat!)),
                      style: TextStyle(
                          fontSize: 13, color: context.palette.label),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            // Kolom catatan (opsional): menjadi deskripsi invoice.
            Text(context.l10n.receiveNoteLabel,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLength: 140,
              textInputAction: TextInputAction.done,
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: context.l10n.receiveNoteHint,
                hintStyle: TextStyle(color: context.palette.hint),
                counterText: '',
                filled: true,
                fillColor: context.palette.cardAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Masa berlaku invoice: bawaan 1 jam seperti sebelumnya.
            // Pilihan lebih panjang untuk invoice yang dibagikan
            // jauh-jauh hari — mis. invoice buyer NuxP2P yang
            // wajib berlaku minimal 26 jam (gateway menolak yang
            // lebih pendek, 7 Des 2026) — chip 30 jam memberi margin.
            Text(context.l10n.receiveExpiryLabel,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final option in _expiryOptions)
                  ChoiceChip(
                    label: Text(_expiryLabel(option)),
                    selected: _expirySecs == option,
                    onSelected: (_) =>
                        setState(() => _expirySecs = option),
                  ),
              ],
            ),
            if (_restoredJitSkipped && _invoice == null) ...[
              const SizedBox(height: 12),
              Text(
                context.l10n.receiveRestoredJitSkippedHint,
                style: TextStyle(
                    fontSize: 12, color: context.palette.warningIcon),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            // Create button
            ElevatedButton(
              onPressed: _loading ? null : _createInvoice,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(context.l10n.createInvoice,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style:
                      const TextStyle(color: Colors.redAccent, fontSize: 13)),
            ],
            if (_received) ...[
              const SizedBox(height: 24),
              Container(
                key: _celebrationKey,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0x2610B981),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0x6610B981),
                  ),
                ),
                child: Column(
                  children: [
                    const AnimatedCheckmark(),
                    const SizedBox(height: 12),
                    Text(context.l10n.paymentReceived,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF34D399))),
                    const SizedBox(height: 6),
                    Text(
                        context.l10n.receivedAmount(context.formatWalletAmount(
                            _receivedMsat ?? BigInt.zero)),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.fundsArrived,
                      style:
                          TextStyle(fontSize: 12, color: context.palette.muted),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    // Penutup manual (keputusan NUX 4 Nov 2026):
                    // perayaan tidak lagi hilang sendiri oleh
                    // timer — user yang menyelesaikannya.
                    ElevatedButton(
                      onPressed: _finishCelebration,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(context.l10n.done),
                    ),
                  ],
                ),
              ),
            ] else if (_invoice != null) ...[
              const SizedBox(height: 24),
              if (_restored) ...[
                Text(
                  context.l10n.receiveRestoredHint,
                  style: TextStyle(
                      fontSize: 12, color: context.palette.warningIcon),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
              ],
              Text(context.l10n.invoiceTitle,
                  style:
                      TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                key: _invoiceKey,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: QrImageView(
                    data: _invoice!,
                    version: QrVersions.auto,
                    size: 220,
                    backgroundColor: Colors.white,
                    // Level H (bukan M): tengah QR tertutup logo
                    // ELNUX, koreksi kesalahan tertinggi menjaga
                    // QR tetap terpindai.
                    errorCorrectionLevel: QrErrorCorrectLevel.H,
                    embeddedImage: const AssetImage('assets/app_icon.png'),
                    embeddedImageStyle: const QrEmbeddedImageStyle(
                      size: Size(46, 46),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.palette.cardAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _invoice!,
                        style: TextStyle(
                            fontSize: 12, color: context.palette.label),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy,
                          color: Color(0xFF34D399)),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: _invoice!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.invoiceCopied)),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.shareInvoiceHint,
                style:
                    TextStyle(fontSize: 12, color: context.palette.muted),
                textAlign: TextAlign.center,
              ),
              // Masa berlaku + keterangan penahanan invoice tahan:
              // angkanya masa berlaku SEBENARNYA (minimum 24 jam,
              // bisa lebih panjang dari chip pilihan), bukan chip
              // yang dipilih user sebelum jalur ditentukan.
              if (_invoiceRoute == ReceiveInvoiceRoute.hold &&
                  _invoiceExpirySecs != null) ...[
                const SizedBox(height: 8),
                Text(
                  context.l10n
                      .receiveHoldNote(_expiryLabel(_invoiceExpirySecs!)),
                  style: TextStyle(
                      fontSize: 12, color: context.palette.muted),
                  textAlign: TextAlign.center,
                ),
              ],
              // Jatuh ke invoice biasa karena jalur tahan tidak
              // tersedia: katakan terus terang supaya user tidak
              // mengira pembayaran aman saat aplikasi tertutup.
              if (_holdFallback) ...[
                const SizedBox(height: 8),
                Text(
                  context.l10n.receiveHoldUnavailableNote,
                  style: TextStyle(
                      fontSize: 12, color: context.palette.warningIcon),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
            // Invoice menunggu pembayaran: simpanan pending yang
            // belum lunas/kedaluwarsa, untuk dituntaskan alih-alih
            // dibiarkan memakan kuota pending di LSP. Ketuk baris
            // menampilkan QR-nya di blok invoice di atas.
            if (_pendingInvoices.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(context.l10n.receivePendingTitle,
                  style:
                      TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                context.l10n.receivePendingHint,
                style:
                    TextStyle(fontSize: 12, color: context.palette.muted),
              ),
              const SizedBox(height: 12),
              for (final pending in _pendingInvoices) ...[
                InkWell(
                  onTap: () => _showPendingInvoice(pending),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: context.palette.cardAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.qr_code_2_rounded,
                            size: 22, color: Color(0xFF34D399)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context
                                    .formatWalletAmount(pending.amountMsat),
                                style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700),
                              ),
                              if ((_pendingNotes[pending.paymentHashHex] ??
                                      '')
                                  .isNotEmpty)
                                Text(
                                  _pendingNotes[pending.paymentHashHex]!,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: context.palette.muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              Text(
                                _pendingRemainingLabel(pending),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: context.palette.muted),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: context.palette.muted),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
            // Kode Bayar Statis (offer Bolt12) — fondasi Mode
            // Toko: satu kode untuk semua pembayaran masuk,
            // pembayar yang menentukan jumlahnya.
            //
            // Seluruh bagian ini disembunyikan dalam konteks
            // offline: invoice dari offer merutekan jalur buta
            // masuknya lewat LSP, jadi kode ini tidak bisa
            // dibayar oleh perangkat di sebelah — menampilkannya
            // hanya menawarkan jalan yang pasti gagal. Yang
            // berlaku offline adalah invoice Bolt11 di atas.
            //
            // Dalam konteks online panelnya tetap tampil, tetapi
            // dinonaktifkan selama belum ada kapasitas terima
            // usable (lihat [staticCodeIsActive]): kode yang
            // belum bisa dibayar tidak ditawarkan sebagai QR,
            // melainkan sebagai penjelasan dan jalan
            // mengaktifkannya (terima lewat invoice dulu).
            if (_konteksOffline) ...[
              // Catatan pengganti (G5.2): bagian Kode Bayar Statis
              // disembunyikan offline karena kodenya tidak bisa
              // dibayar tanpa internet — tetapi celah kosong membuat
              // pengguna mengira kodenya terhapus/rusak. Catatan
              // ini menjelaskan alasannya dan mengarahkan ke
              // invoice di atas (formulir pembuatannya selalu ada
              // di atas; QR-nya tampil di sana sesudah dibuat).
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_2_rounded,
                    size: 16,
                    color: context.palette.muted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.l10n.staticCodeOfflineNote,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.palette.muted,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ] else ...[
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: _toggleStaticCode,
              icon: const Icon(Icons.qr_code_2_rounded, size: 20),
              label: Text(context.l10n.staticCodeTitle,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: _staticActive == false
                    ? context.palette.muted
                    : const Color(0xFF34D399),
                side: BorderSide(
                    color: _staticActive == false
                        ? context.palette.border
                        : const Color(0xFF10B981).withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            if (_staticOpen) ...[
              const SizedBox(height: 16),
              if (_staticLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Color(0xFF34D399)),
                  ),
                )
              else if (_staticActive == false) ...[
                // Panel dinonaktifkan: belum ada kapasitas terima
                // usable, jadi kode ini belum bisa dibayar —
                // tampilkan alasannya dalam bahasa polos, bukan
                // QR yang pasti gagal di sisi pembayar.
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      Icon(Icons.qr_code_2_rounded,
                          size: 40, color: context.palette.muted),
                      const SizedBox(height: 10),
                      Text(
                        context.l10n.staticCodeInactive,
                        style: TextStyle(
                            fontSize: 13, color: context.palette.muted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ]
              else if (_staticOffer != null) ...[
                Container(
                  key: _staticKey,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: QrImageView(
                      data: _staticOffer!,
                      version: QrVersions.auto,
                      size: 220,
                      backgroundColor: Colors.white,
                      errorCorrectionLevel: QrErrorCorrectLevel.H,
                      embeddedImage:
                          const AssetImage('assets/app_icon.png'),
                      embeddedImageStyle: const QrEmbeddedImageStyle(
                        size: Size(46, 46),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.palette.cardAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _staticOffer!,
                          style: TextStyle(
                              fontSize: 12, color: context.palette.label),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy,
                            color: Color(0xFF34D399)),
                        onPressed: () {
                          Clipboard.setData(
                              ClipboardData(text: _staticOffer!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text(context.l10n.staticCodeCopied)),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.staticCodeHint,
                  style: TextStyle(
                      fontSize: 12, color: context.palette.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                // Label offer yang berlaku + jalan mengubahnya
                // (custom user; kosong = bawaan).
                Text(
                  '${context.l10n.staticCodeLabelTitle}: $_offerDescription',
                  style: TextStyle(
                      fontSize: 12, color: context.palette.muted),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: _staticLoading ? null : _editOfferLabel,
                  child: Text(context.l10n.staticCodeLabelEdit),
                ),
              ] else if (_staticError != null) ...[
                Text(_staticError!,
                    style: const TextStyle(
                        color: Colors.redAccent, fontSize: 13),
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _staticLoading ? null : _loadStaticOffer,
                  child: Text(context.l10n.updateRetry),
                ),
              ],
            ],
            ],
          ],
        ),
      ),
    );
  }
}

