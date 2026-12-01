import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../locale_controller.dart';
import '../services/jelajah_registry.dart';
import '../services/lsp_service.dart';
import '../services/market_info.dart';
import '../services/rental_orders.dart';
import '../services/sewa_service.dart';
import '../theme.dart';
import '../unit_controller.dart';
import '../utils/format.dart';
import '../utils/friendly_error.dart';
import 'rental_order_screen.dart';

/// Ikon tiap tier paket sewa — dekorasi kartu plan (NUX, 1 Des 2026):
/// ikon mengikuti nama paketnya (tunas → piala). Tier tak dikenal
/// (paket baru dari server) → ikon tagihan umum, bukan crash.
IconData rentalTierIcon(String packageId) {
  return switch (packageId.split('-').first) {
    'kecil' => Icons.spa_rounded,
    'sedang' => Icons.eco_rounded,
    'besar' => Icons.park_rounded,
    'raksasa' => Icons.terrain_rounded,
    'paus' => Icons.waves_rounded,
    'jumbo' => Icons.flight_rounded,
    'kolosal' => Icons.account_balance_rounded,
    'titan' => Icons.bolt_rounded,
    'legenda' => Icons.emoji_events_rounded,
    _ => Icons.local_offer_rounded,
  };
}

/// Lencana kecil ikon tier — aksen hijau yang sama dengan kartu
/// Sewaku (bukan warna per tier: dekorasi sedikit saja).
Widget _lencanaTier(String packageId) {
  return Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      color: const Color(0xFF34D399).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(
      rentalTierIcon(packageId),
      size: 20,
      color: const Color(0xFF10B981),
    ),
  );
}

/// Layar Jelajah — pengganti tab Pasar.
///
/// Tiga seksi dalam satu halaman bergulir (keputusan NUX
/// 25 Nov 2026, urutan dikoreksi 04:25):
///
/// 1. **Info Pasar** (baca-saja): harga NUX terakhir dalam IDR dari
///    kuotasi langsung CoinPaprika (satu panggilan), perubahan 24
///    jam bergulir, tinggi blok dari electrs tim, dan cap waktu
///    pembaruan. Seksi disembunyikan dengan anggun bila sumber
///    harga tidak terjangkau — tidak pernah menampilkan angka nol
///    atau angka basi tanpa cap waktu.
/// 2. **Etalase Sewa Channel** (baru, 30 Nov 2026 — penahanan UI
///    NUX 25 Nov diangkat 30 Nov 19:31): kartu-kartu paket sewa
///    dari mesin sewa (harga dari server, bukan hardcode).
///    Hanya tampil di build testnet — layanan sewa mainnet belum
///    ada (Fase D langkah 4), jadi di mainnet seksi ini
///    disembunyikan.
/// 3. **Direktori Toko**: daftar toko Mode Toko terkurasi tim dari
///    berkas registri statis. Kartu toko murni informasi (nama,
///    wilayah, jam, catatan, lencana program poin) dengan satu
///    tindakan netral: Salin Offer. Tidak ada tombol beli/jual/
///    tukar/bayar di layar ini — pembayaran belanja tetap rupiah
///    sesuai pedoman Mode Toko dan hukum Indonesia (kripto adalah
///    aset yang diperdagangkan, bukan alat pembayaran).
class JelajahScreen extends StatefulWidget {
  const JelajahScreen({
    super.key,
    required this.lspService,
    this.sewaService,
    this.rentalStore,
  });

  final LspService lspService;

  /// Bisa disuntik (tes); bawaan memakai layanan nyata.
  final SewaService? sewaService;
  final RentalOrderStore? rentalStore;

  @override
  State<JelajahScreen> createState() => _JelajahScreenState();
}

class _JelajahScreenState extends State<JelajahScreen> {
  final _registryService = JelajahRegistryService();
  final _marketService = MarketInfoService();
  final _searchController = TextEditingController();
  final _lacakController = TextEditingController();
  late final SewaService _sewa;
  late final RentalOrderStore _store;

  bool _loading = true;
  bool _melacak = false;
  JelajahRegistryResult _registry =
      const JelajahRegistryResult(stores: []);
  NuxMarketInfo? _market;
  String? _city;
  String _query = '';

  /// Paket sewa dari server (null = belum dimuat / gagal —
  /// dibedakan lewat [_packagesFailed]).
  List<SewaPackage>? _packages;
  bool _packagesFailed = false;

  /// Order sewa dompet ini yang tersimpan lokal.
  List<RentalRecord> _rentals = const [];

  @override
  void initState() {
    super.initState();
    _sewa = widget.sewaService ?? SewaService();
    _store = widget.rentalStore ?? RentalOrderStore();
    _muat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _lacakController.dispose();
    super.dispose();
  }

  Future<void> _muat({bool paksaSegar = false}) async {
    final hasil = await Future.wait<Object?>([
      _registryService.muat(),
      _marketService.muat(paksaSegar: paksaSegar),
      if (_sewa.enabled) _sewa.fetchPackages(),
      _store.load(),
    ]);
    if (!mounted) return;
    setState(() {
      _registry = hasil[0] as JelajahRegistryResult;
      _market = hasil[1] as NuxMarketInfo?;
      if (_sewa.enabled) {
        _packages = hasil[2] as List<SewaPackage>?;
        _packagesFailed = _packages == null;
      }
      _rentals = hasil[_sewa.enabled ? 3 : 2] as List<RentalRecord>;
      _loading = false;
    });
    // Segarkan status order yang belum terminal di latar (best-effort,
    // jangan menahan muatan halaman): order yang sudah aktif di
    // server ikut terbarui hitung mundurnya.
    _segarkanSewaku();
    _sinkronkanDaftarSewa();
  }

  /// Tarik status terbaru tiap order sewa yang belum terminal,
  /// simpan hasilnya. Gagal jaringan = diam (data lokal tetap
  /// tampil, coba lagi di muat berikutnya).
  Future<void> _segarkanSewaku() async {
    if (!_sewa.enabled) return;
    var berubah = false;
    for (final record in _rentals) {
      final step = rentalStepFromStatus(record.status);
      if (step == RentalStep.done || step == RentalStep.failed) continue;
      final fresh = await _sewa.fetchOrder(record.orderId);
      if (fresh != null &&
          (fresh.status != record.status ||
              fresh.expiresAt != record.expiresAt ||
              fresh.userChannelId != record.userChannelId)) {
        await _store.upsert(
          RentalRecord.fromOrder(fresh, record.packageLabel),
        );
        berubah = true;
      }
    }
    if (berubah && mounted) {
      final segar = await _store.load();
      if (!mounted) return;
      setState(() => _rentals = segar);
    }
  }

  /// Tarik daftar order dompet ini dari server lalu simpan yang
  /// belum ada di Sewaku lokal. Ini yang menampilkan order lama
  /// (dibuat sebelum etalase ada) tanpa perlu ID satu-satu.
  /// Best-effort seperti [_segarkanSewaku]: node belum jalan /
  /// jaringan gagal = diam, coba lagi di muat berikutnya.
  Future<void> _sinkronkanDaftarSewa() async {
    if (!_sewa.enabled) return;
    String nodeId;
    try {
      nodeId = await widget.lspService.ownNodeId();
    } catch (_) {
      return;
    }
    final daftar = await _sewa.fetchOrders(nodeId);
    if (daftar.isEmpty || !mounted) return;
    var berubah = false;
    for (final order in daftar) {
      if (_rentals.any((r) => r.orderId == order.orderId)) continue;
      SewaPackage? paket;
      for (final p in _packages ?? const <SewaPackage>[]) {
        if (p.id == order.packageId) paket = p;
      }
      await _store.upsert(
        RentalRecord.fromOrder(order, paket?.label ?? order.packageId),
      );
      berubah = true;
    }
    if (berubah && mounted) {
      final segar = await _store.load();
      if (!mounted) return;
      setState(() => _rentals = segar);
    }
  }

  /// Lacak satu order lama dari server lewat ID-nya lalu simpan
  /// ke Sewaku lokal. Dipakai untuk order yang dibuat sebelum
  /// etalase ada (uji backend 26–27 Nov 2026) dan sesudah
  /// install ulang — dua-duanya tidak pernah tersimpan di HP.
  Future<void> _lacakOrder() async {
    final id = _lacakController.text.trim();
    if (id.isEmpty || _melacak) return;
    setState(() => _melacak = true);
    final order = await _sewa.fetchOrder(id);
    if (!mounted) return;
    setState(() => _melacak = false);
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.rentalTrackNotFound)),
      );
      return;
    }
    SewaPackage? paket;
    for (final p in _packages ?? const <SewaPackage>[]) {
      if (p.id == order.packageId) paket = p;
    }
    await _store.upsert(
      RentalRecord.fromOrder(order, paket?.label ?? order.packageId),
    );
    final segar = await _store.load();
    if (!mounted) return;
    setState(() => _rentals = segar);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.rentalTrackFound)),
    );
  }

  String _jam(DateTime waktu) => DateFormat('HH:mm').format(waktu);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final palette = context.palette;
    final tokoTampil = filterJelajahStores(
      _registry.stores,
      city: _city,
      query: _query,
    );
    return RefreshIndicator(
      onRefresh: () => _muat(paksaSegar: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
        children: [
          if (_market != null) ...[
            _kartuPasar(context, _market!),
            const SizedBox(height: 22),
          ],
          if (_sewa.enabled) ...[
            _seksiSewa(context),
            const SizedBox(height: 22),
          ],
          _kepalaDirektori(context),
          const SizedBox(height: 10),
          _barisSaring(context),
          const SizedBox(height: 12),
          if (_registry.stores.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                context.l10n.jelajahEmpty,
                style: TextStyle(fontSize: 13, color: palette.muted),
                textAlign: TextAlign.center,
              ),
            )
          else if (tokoTampil.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                context.l10n.jelajahNoResults,
                style: TextStyle(fontSize: 13, color: palette.muted),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...tokoTampil.map((toko) => _kartuToko(context, toko)),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------
  // Seksi Info Pasar
  // ------------------------------------------------------------------

  Widget _kartuPasar(BuildContext context, NuxMarketInfo info) {
    final palette = context.palette;
    final hargaIdr = info.priceIdr;
    final perubahan = info.changePct;
    final naik = (perubahan ?? 0) >= 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('NUX',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(context.l10n.jelajahSource,
                    style: TextStyle(fontSize: 12, color: palette.muted)),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 19),
                color: palette.muted,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _muat(paksaSegar: true),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatIdr(hargaIdr),
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800),
              ),
              if (perubahan != null) ...[
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${naik ? '▲' : '▼'} ${perubahan.abs().toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: naik
                          ? const Color(0xFF34D399)
                          : const Color(0xFFF87171),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (perubahan != null) context.l10n.jelajahChange24h,
              context.l10n.jelajahUpdated(_jam(info.fetchedAt)),
            ].join('  ·  '),
            style: TextStyle(fontSize: 12, color: palette.muted),
          ),
          if (info.blockHeight != null) ...[
            const SizedBox(height: 6),
            Text(
              '${context.l10n.jelajahBlockHeight}: '
              '${formatRupiah(info.blockHeight!)}',
              style: TextStyle(fontSize: 12, color: palette.muted),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            context.l10n.jelajahDisclaimer,
            style: TextStyle(fontSize: 11, color: palette.faint),
          ),
        ],
      ),
    );
  }

  /// Harga rupiah: bulat bergaya id_ID untuk nilai umum; dua desimal
  /// (koma) bila nilainya sangat kecil agar tidak tampil "Rp 0".
  String _formatIdr(double nilai) {
    if (nilai >= 20) return 'Rp ${formatRupiah(nilai.round())}';
    return 'Rp ${nilai.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  // ------------------------------------------------------------------
  // Seksi Sewa Channel (etalase)
  // ------------------------------------------------------------------

  Widget _seksiSewa(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final sewaku = _rentals
        .where((r) {
          final step = rentalStepFromStatus(r.status);
          return step != RentalStep.done && step != RentalStep.failed;
        })
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                l10n.rentalTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          l10n.rentalSubtitle,
          style: TextStyle(fontSize: 12, color: palette.muted),
        ),
        const SizedBox(height: 10),
        if (sewaku.isNotEmpty) ...[
          ...sewaku.map((record) => _kartuSewaku(context, record)),
          const SizedBox(height: 6),
        ],
        // Lacak order lama dari server lewat ID-nya: order yang
        // dibuat sebelum etalase ada (uji backend 26–27 Nov 2026)
        // tidak pernah tersimpan di HP, jadi tidak tampil di
        // Sewaku — ini jalan masuknya kembali (juga pemulih
        // sesudah install ulang, yang menghapus simpanan lokal).
        Text(
          l10n.rentalTrackTitle,
          style: TextStyle(fontSize: 12, color: palette.muted),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _lacakController,
                decoration: InputDecoration(
                  hintText: l10n.rentalTrackHint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _melacak ? null : _lacakOrder,
              child: Text(l10n.rentalTrackButton),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_packages == null && !_packagesFailed)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (_packagesFailed)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.rentalLoadFailed,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: () => _muat(paksaSegar: true),
                  child: Text(l10n.rentalRetry),
                ),
              ],
            ),
          )
        else
          ..._packages!.map((paket) => _kartuPaket(context, paket)),
      ],
    );
  }

  /// Kartu satu sewa yang sedang berjalan — ketuk untuk membuka
  /// layar order (lanjutkan bayar / pantau / lihat hitung mundur).
  Widget _kartuSewaku(BuildContext context, RentalRecord record) {
    final l10n = context.l10n;
    final palette = context.palette;
    final sisa = record.expiresAt == null
        ? null
        : rentalRemainingParts(
            expiresAtEpoch: record.expiresAt!,
            now: DateTime.now(),
          );
    return GestureDetector(
      onTap: () => _bukaSewaku(context, record),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF34D399).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF34D399).withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.rentalChannelLabel(
                      rentalLocalizedLabel(
                        l10n,
                        record.packageId,
                        record.durationSecs,
                        record.packageLabel,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sisa == null
                        ? _labelStatusSewa(context, record.status)
                        : sisa.expired
                        ? l10n.rentalExpired
                        : _teksSisa(context, sisa),
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  String _labelStatusSewa(BuildContext context, String status) {
    return switch (rentalStepFromStatus(status)) {
      RentalStep.awaitingPayment => context.l10n.rentalPayTitle,
      RentalStep.paid => context.l10n.rentalPaid,
      RentalStep.opening => context.l10n.rentalOpening,
      RentalStep.active => context.l10n.rentalActive,
      RentalStep.closing => context.l10n.rentalClosing,
      RentalStep.done => context.l10n.rentalDone,
      RentalStep.failed => context.l10n.rentalFailed,
    };
  }

  String _teksSisa(
    BuildContext context,
    ({int days, int hours, int minutes, bool expired}) sisa,
  ) {
    final l10n = context.l10n;
    if (sisa.days > 0) {
      return l10n.rentalRemainingDays(sisa.days, sisa.hours);
    }
    if (sisa.hours > 0) {
      return l10n.rentalRemainingHours(sisa.hours, sisa.minutes);
    }
    return l10n.rentalRemainingMinutes(sisa.minutes);
  }

  Future<void> _bukaSewaku(BuildContext context, RentalRecord record) async {
    final order = SewaOrder(
      orderId: record.orderId,
      packageId: record.packageId,
      buyerNodeId: '',
      capacityNusan: record.capacityNusan,
      durationSecs: record.durationSecs,
      feeNusan: record.feeNusan,
      invoice: record.invoice,
      paymentHash: '',
      status: record.status,
      userChannelId: record.userChannelId,
      channelReadyAt: record.channelReadyAt,
      expiresAt: record.expiresAt,
      createdAt: record.updatedAtMs ~/ 1000,
    );
    final package = SewaPackage(
      id: record.packageId,
      label: record.packageLabel,
      capacityNusan: record.capacityNusan,
      durationSecs: record.durationSecs,
      feeNusan: record.feeNusan,
    );
    final result = await Navigator.push<RentalOrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => RentalOrderScreen(
          order: order,
          package: package,
          lspService: widget.lspService,
          sewaService: _sewa,
        ),
      ),
    );
    if (result == RentalOrderResult.newOrder) {
      _bukaDetailPaket(package);
      return;
    }
    await _segarkanSewaku();
    if (mounted) setState(() {});
  }

  Widget _kartuPaket(BuildContext context, SewaPackage paket) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _lencanaTier(paket.id),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  rentalLocalizedLabel(
                    l10n,
                    paket.id,
                    paket.durationSecs,
                    paket.label,
                  ),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                context.formatWalletAmount(
                  BigInt.from(paket.capacityNusan * 1000),
                ),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${l10n.rentalDays(paket.durationDays)}  ·  '
            '${l10n.rentalFee}: '
            '${context.formatWalletAmount(
              BigInt.from(paket.feeNusan * 1000),
            )}',
            style: TextStyle(fontSize: 12, color: palette.muted),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: () => _bukaDetailPaket(paket),
              child: Text(l10n.rentalRentButton),
            ),
          ),
        ],
      ),
    );
  }

  /// Lembar detail paket → tombol Sewa membuat order lalu membuka
  /// layar menunggu. Galat pembuatan order dipetakan ke pesan
  /// ramah (bukan mentah server).
  Future<void> _bukaDetailPaket(SewaPackage paket) async {
    final l10n = context.l10n;
    final palette = context.palette;
    final buat = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _lencanaTier(paket.id),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    rentalLocalizedLabel(
                      l10n,
                      paket.id,
                      paket.durationSecs,
                      paket.label,
                    ),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _barisDetail(
              sheetCtx,
              l10n.rentalCapacity,
              sheetCtx.formatWalletAmount(
                BigInt.from(paket.capacityNusan * 1000),
              ),
            ),
            _barisDetail(
              sheetCtx,
              l10n.rentalDuration,
              l10n.rentalDays(paket.durationDays),
            ),
            _barisDetail(
              sheetCtx,
              l10n.rentalFee,
              sheetCtx.formatWalletAmount(
                BigInt.from(paket.feeNusan * 1000),
              ),
            ),
            const SizedBox(height: 12),
            _manfaat(sheetCtx, l10n.rentalBenefitNoCapital),
            _manfaat(sheetCtx, l10n.rentalBenefitNoWait),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.phone_android_rounded,
                    size: 18,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.rentalStayConnectedHint,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(sheetCtx, true),
                child: Text(
                  l10n.rentalRentPayButton(
                    sheetCtx.formatWalletAmount(
                      BigInt.from(paket.feeNusan * 1000),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (buat != true || !mounted) return;
    await _buatOrder(paket);
  }

  Widget _barisDetail(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style:
                  TextStyle(fontSize: 13, color: context.palette.muted),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _manfaat(BuildContext context, String teks) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_rounded,
              size: 17, color: Color(0xFF34D399)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(teks, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Future<void> _buatOrder(SewaPackage paket) async {
    final l10n = context.l10n;
    String? nodeId;
    try {
      nodeId = await widget.lspService.ownNodeId();
    } catch (_) {
      nodeId = null;
    }
    if (nodeId == null || !mounted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.rentalNodeNotReady)),
      );
      return;
    }
    SewaOrder order;
    try {
      order = await _sewa.createOrder(
        package: paket,
        buyerNodeId: nodeId,
      );
    } on SewaException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_pesanGalatOrder(e))),
      );
      return;
    }
    if (!mounted) return;
    await _store.upsert(RentalRecord.fromOrder(order, paket.label));
    final result = await Navigator.push<RentalOrderResult>(
      context,
      MaterialPageRoute(
        builder: (_) => RentalOrderScreen(
          order: order,
          package: paket,
          lspService: widget.lspService,
          sewaService: _sewa,
        ),
      ),
    );
    if (result == RentalOrderResult.newOrder && mounted) {
      _bukaDetailPaket(paket);
      return;
    }
    await _segarkanSewaku();
    if (mounted) setState(() {});
  }

  String _pesanGalatOrder(SewaException e) {
    final l10n = context.l10n;
    return switch (e.code) {
      'too_many_orders' => l10n.rentalTooManyOrders,
      'insufficient_treasury' => l10n.rentalNoTreasury,
      'ctrl_error' => l10n.rentalCtrlError,
      _ => friendlyError(
        e,
        fallback: l10n.rentalOrderFailed,
        l10n: l10n,
      ),
    };
  }

  // ------------------------------------------------------------------
  // Seksi Direktori Toko
  // ------------------------------------------------------------------

  Widget _kepalaDirektori(BuildContext context) {
    final palette = context.palette;
    final waktu = _registry.fetchedAt;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(context.l10n.jelajahDirectory,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        if (waktu != null)
          Text(
            context.l10n.jelajahDirectoryUpdated(_jam(waktu)),
            style: TextStyle(fontSize: 11, color: palette.faint),
          ),
      ],
    );
  }

  Widget _barisSaring(BuildContext context) {
    final palette = context.palette;
    final kota = jelajahCities(_registry.stores);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: context.l10n.jelajahSearchHint,
              prefixIcon: const Icon(Icons.search, size: 19),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (nilai) => setState(() => _query = nilai),
          ),
        ),
        if (kota.length > 1) ...[
          const SizedBox(width: 10),
          DropdownButton<String?>(
            value: _city,
            underline: const SizedBox.shrink(),
            style: TextStyle(fontSize: 13, color: palette.label),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(context.l10n.jelajahAllCities),
              ),
              ...kota.map(
                (nama) => DropdownMenuItem<String?>(
                  value: nama,
                  child: Text(nama),
                ),
              ),
            ],
            onChanged: (nilai) => setState(() => _city = nilai),
          ),
        ],
      ],
    );
  }

  Widget _kartuToko(BuildContext context, JelajahStore toko) {
    final palette = context.palette;
    final wilayah = [
      if (toko.city.isNotEmpty) toko.city,
      if (toko.area.isNotEmpty) toko.area,
    ].join(' • ');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(toko.name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              if (toko.pointsProgram)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF34D399).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    context.l10n.jelajahPointsProgram,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF34D399),
                    ),
                  ),
                ),
            ],
          ),
          if (wilayah.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(wilayah,
                style: TextStyle(fontSize: 12, color: palette.muted)),
          ],
          if (toko.addressNote.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(toko.addressNote,
                style: TextStyle(fontSize: 12, color: palette.muted)),
          ],
          if (toko.hours.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(toko.hours,
                style: TextStyle(fontSize: 12, color: palette.muted)),
          ],
          if (toko.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(toko.note, style: const TextStyle(fontSize: 13)),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.copy, size: 15),
              label: Text(context.l10n.jelajahCopyOffer),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: toko.offer));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(context.l10n.jelajahOfferCopied)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
