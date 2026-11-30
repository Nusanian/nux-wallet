import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../locale_controller.dart';
import '../services/lsp_service.dart';
import '../services/rental_orders.dart';
import '../services/sewa_service.dart';
import '../theme.dart';
import '../unit_controller.dart';
import '../utils/format.dart';
import '../utils/friendly_error.dart';

/// Hasil layar order sewa (untuk pemanggil di Jelajah).
enum RentalOrderResult {
  /// Alur selesai / pengguna kembali (order tersimpan lokal).
  done,

  /// Pengguna minta order baru (bayar gagal / order batal).
  newOrder,
}

/// Layar menunggu order sewa channel.
///
/// Alur (rancangan §5 + §16):
/// 1. Order sudah dibuat (invoice fee di tangan) — layar ini
///    menampilkan invoice + tombol bayar dari saldo ELNUX.
/// 2. Sesudah bayar, layar mem-poll status order tiap 5 detik:
///    awaiting_payment → paid → opening → active. Server yang
///    mendeteksi pembayaran (bukan aplikasi) — aplikasi hanya
///    memantau status order.
/// 3. **Tetap di aplikasi sampai channel siap** (keputusan NUX
///    27 Nov 2026, §16): pemberitahuan utama di layar menunggu
///    sesudah bayar + petunjuk singkat sebelum bayar. HP yang
///    ditutup membuat order macet di `paid` (mesin tidak bisa
///    dial — lihat §16) sampai HP terhubung lagi.
/// 4. Aktif → tampil kapasitas, "bisa terima sampai ~X"
///    (kapasitas − cadangan channel 1%), dan hitung mundur.
///    Order tersimpan lokal di setiap perubahan status supaya
///    hitung mundur tampil di kartu Kelola Channel.
class RentalOrderScreen extends StatefulWidget {
  const RentalOrderScreen({
    super.key,
    required this.order,
    required this.package,
    required this.lspService,
    this.sewaService,
    this.rentalStore,
  });

  final SewaOrder order;
  final SewaPackage package;
  final LspService lspService;
  final SewaService? sewaService;
  final RentalOrderStore? rentalStore;

  @override
  State<RentalOrderScreen> createState() => _RentalOrderScreenState();
}

class _RentalOrderScreenState extends State<RentalOrderScreen> {
  late final SewaService _sewa;
  late final RentalOrderStore _store;
  late SewaOrder _order;
  Timer? _timer;
  bool _paying = false;
  bool _paidLocally = false;
  bool _pollFailed = false;
  String? _payError;

  @override
  void initState() {
    super.initState();
    _sewa = widget.sewaService ?? SewaService();
    _store = widget.rentalStore ?? RentalOrderStore();
    _order = widget.order;
    _saveOrder();
    _startPolling();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _saveOrder() async {
    await _store.upsert(
      RentalRecord.fromOrder(_order, widget.package.label),
    );
  }

  void _startPolling() {
    if (_order.isTerminal) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
    _poll();
  }

  Future<void> _poll() async {
    if (!mounted) return;
    final fresh = await _sewa.fetchOrder(_order.orderId);
    if (!mounted) return;
    if (fresh == null) {
      // Jaringan gagal / order belum dikenal — pertahankan status
      // lama, coba lagi siklus berikut (fail-open).
      setState(() => _pollFailed = true);
      return;
    }
    final changed = fresh.status != _order.status ||
        fresh.userChannelId != _order.userChannelId ||
        fresh.expiresAt != _order.expiresAt;
    setState(() {
      _order = fresh;
      _pollFailed = false;
    });
    if (changed) await _saveOrder();
    if (fresh.isTerminal) _timer?.cancel();
  }

  Future<void> _bayar() async {
    if (_paying) return;
    setState(() {
      _paying = true;
      _payError = null;
    });
    try {
      await widget.lspService.payInvoice(_order.invoice);
      if (!mounted) return;
      setState(() {
        _paying = false;
        _paidLocally = true;
      });
      // Pembayaran hanya berarti perintah kirim DITERIMA node —
      // hasil akhir dipantau lewat status order (server yang
      // mendeteksi lunas). Polling sudah jalan.
      _poll();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _payError = friendlyError(
          e,
          fallback: context.l10n.rentalPayFailed,
          l10n: context.l10n,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final step = rentalStepFromStatus(_order.status);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.rentalTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              Navigator.pop(context, RentalOrderResult.done),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kartuPaket(context),
            const SizedBox(height: 14),
            switch (step) {
              RentalStep.awaitingPayment =>
                _paidLocally
                    ? _kartuMenunggu(
                        context,
                        l10n.rentalWaitPayment,
                        showStayConnected: true,
                      )
                    : _kartuBayar(context),
              RentalStep.paid => _kartuMenunggu(
                context,
                l10n.rentalPaid,
                showStayConnected: true,
              ),
              RentalStep.opening => _kartuMenunggu(
                context,
                l10n.rentalOpening,
                showStayConnected: true,
              ),
              RentalStep.active => _kartuAktif(context),
              RentalStep.closing => _kartuMenunggu(
                context,
                l10n.rentalClosing,
                showStayConnected: false,
              ),
              RentalStep.done => _kartuSelesai(
                context,
                l10n.rentalDone,
                showNewOrder: false,
              ),
              RentalStep.failed => _kartuSelesai(
                context,
                l10n.rentalFailed,
                showNewOrder: true,
              ),
            },
            if (_pollFailed) ...[
              const SizedBox(height: 12),
              Text(
                l10n.rentalPollFailed,
                style: TextStyle(fontSize: 12, color: palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kartuPaket(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rentalLocalizedLabel(
              l10n,
              widget.package.id,
              widget.package.durationSecs,
              widget.package.label,
            ),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          _baris(
            context,
            l10n.rentalCapacity,
            context.formatWalletAmount(
              BigInt.from(widget.package.capacityNusan * 1000),
            ),
          ),
          _baris(
            context,
            l10n.rentalDuration,
            l10n.rentalDays(widget.package.durationDays),
          ),
          _baris(
            context,
            l10n.rentalFee,
            context.formatWalletAmount(
              BigInt.from(widget.package.feeNusan * 1000),
            ),
          ),
        ],
      ),
    );
  }

  Widget _baris(BuildContext context, String label, String value) {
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

  Widget _kartuBayar(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.rentalPayTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.rentalPayFromBalanceHint(
              context.formatWalletAmount(
                BigInt.from(widget.package.feeNusan * 1000),
              ),
            ),
            style: TextStyle(fontSize: 13, color: palette.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.rentalPayInvoiceLabel,
                  style: TextStyle(fontSize: 12, color: palette.muted),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: _order.invoice),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.rentalInvoiceCopied)),
                  );
                },
                icon: const Icon(Icons.copy, size: 15),
                label: Text(l10n.rentalCopyInvoice),
              ),
            ],
          ),
          Text(
            _order.invoice,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.rentalPayExpiry,
            style: TextStyle(fontSize: 12, color: palette.muted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _paying ? null : _bayar,
              child: _paying
                  ? Text(l10n.rentalPaying)
                  : Text(l10n.rentalPayFromBalance),
            ),
          ),
          if (_payError != null) ...[
            const SizedBox(height: 10),
            Text(
              _payError!,
              style: const TextStyle(fontSize: 13, color: Colors.redAccent),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(
                  context,
                  RentalOrderResult.newOrder,
                ),
                child: Text(l10n.rentalNewOrder),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _petunjukTetap(context),
        ],
      ),
    );
  }

  /// Pemberitahuan §16 — penempatan utama di layar menunggu
  /// sesudah bayar; versi singkat sebelum bayar.
  Widget _petunjukTetap(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.phone_android_rounded,
              size: 18, color: Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.rentalStayConnectedTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.rentalStayConnectedBody,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuMenunggu(
    BuildContext context,
    String pesan, {
    required bool showStayConnected,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  pesan,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (showStayConnected) ...[
            const SizedBox(height: 12),
            _petunjukTetap(context),
          ],
        ],
      ),
    );
  }

  Widget _kartuAktif(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    // Inbound awal = kapasitas − cadangan channel 1% di sisi LSP
    // (rancangan §18 + semantik terima 27 Nov): yang bisa diterima
    // penyewa sesudah channel siap. Tampil sebagai perkiraan.
    final bisaTerimaNusan = _order.capacityNusan * 99 ~/ 100;
    final sisa = _order.expiresAt == null
        ? null
        : rentalRemainingParts(
            expiresAtEpoch: _order.expiresAt!,
            now: DateTime.now(),
          );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF34D399), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.rentalActive,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.rentalCanReceive(
              context.formatWalletAmount(
                BigInt.from(bisaTerimaNusan * 1000),
              ),
            ),
            style: const TextStyle(fontSize: 13),
          ),
          if (sisa != null && !sisa.expired) ...[
            const SizedBox(height: 6),
            Text(
              _teksSisa(context, sisa),
              style: TextStyle(fontSize: 13, color: palette.muted),
            ),
          ],
          if (_order.expiresAt != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.rentalExpiresOn(
                formatFullDateTime(
                  DateTime.fromMillisecondsSinceEpoch(
                    _order.expiresAt! * 1000,
                  ),
                  locale: Localizations.localeOf(context).languageCode,
                ),
              ),
              style: TextStyle(fontSize: 12, color: palette.muted),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, RentalOrderResult.done),
              child: Text(l10n.rentalDoneButton),
            ),
          ),
        ],
      ),
    );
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

  Widget _kartuSelesai(
    BuildContext context,
    String pesan, {
    required bool showNewOrder,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pesan,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: showNewOrder
                ? OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      RentalOrderResult.newOrder,
                    ),
                    child: Text(context.l10n.rentalNewOrder),
                  )
                : ElevatedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      RentalOrderResult.done,
                    ),
                    child: Text(context.l10n.rentalDoneButton),
                  ),
          ),
        ],
      ),
    );
  }
}
