import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ldk_node/src/generated/api/types.dart'
    show
        ConfirmationStatus_Unconfirmed,
        PaymentDirection,
        PaymentKind_Onchain,
        PaymentStatus;

import '../locale_controller.dart';
import '../services/deposit_progress.dart';
import '../services/lsp_service.dart';
import '../services/onchain_address_store.dart';
import '../services/onchain_history_store.dart';
import '../theme.dart';
import '../unit_controller.dart';
import '../utils/format.dart';
import 'onchain_send_screen.dart';

/// Layar Dompet On-chain — saldo dompet on-chain internal node
/// beserta alamat depositnya. Dibuka dari baris Dompet On-chain
/// di Profil.
///
/// Dana hasil penutupan channel kembali ke dompet ini; sebelum
/// halaman ini ada, angkanya hanya terlihat di layar uji — dan
/// baris on-chain di kartu saldo Beranda terbukti membuat kartu
/// membengkak (QA visual build 109), jadi rumahnya pindah ke sini.
/// Angka utama kartu Beranda tetap khusus Lightning.
class OnchainScreen extends StatefulWidget {
  final LspService lspService;
  final DepositProgressService? depositProgressService;
  final OnchainHistoryStore? historyStore;

  const OnchainScreen({
    super.key,
    required this.lspService,
    this.depositProgressService,
    this.historyStore,
  });

  @override
  State<OnchainScreen> createState() => _OnchainScreenState();
}

class _OnchainScreenState extends State<OnchainScreen> {
  final _addressStore = OnchainAddressStore();
  late final DepositProgressService _depositProgress;
  OnchainOverview? _overview;
  String? _address;
  bool _loading = true;
  bool _refreshingAddress = false;
  List<PendingDeposit> _pendingDeposits = const [];
  Timer? _depositTimer;
  List<OnchainSendRecord> _history = const [];

  /// Status kiriman keluar dari riwayat node per txid:
  /// (status pembayaran, konfirmasi tercapai atau null).
  Map<String, (PaymentStatus, int?)> _outboundStatus = const {};
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _depositProgress =
        widget.depositProgressService ?? DepositProgressService();
    // Muat utama dulu (saldo + alamat) supaya layar tampil
    // secepatnya; deposit/riwayat menyusul sesudahnya. Menembak
    // ketiganya bersamaan membuat panggilan FFI berebut antrean
    // bridge yang sama dan spinner layar ikut menunggu
    // listPayments yang paling berat (temuan NUX 15 Des 2026:
    // Dompet On-chain slow response dibanding versi sebelumnya).
    _muat().then((_) {
      if (!mounted) return;
      _muatDeposit();
      _muatRiwayat();
      // Buka layar memicu sinkronisasi sungguhan lalu baca ulang:
      // tanpa ini layar hanya menampilkan data lokal yang bisa
      // berumur sampai interval latar node (temuan NUX 2 Jan
      // 2027). Sesudah muat pertama supaya layar tampil dulu
      // dengan nilai terakhir, bukan menunggu electrum.
      _sinkronLaluMuatUlang();
    });
  }

  @override
  void dispose() {
    _depositTimer?.cancel();
    super.dispose();
  }

  /// Muat deposit yang belum mencapai 6/6: riwayat dari
  /// node + tinggi ujung dari electrs. Gagal-terbuka penuh —
  /// kegagalan di sini tidak boleh merusak layar saldo: daftar
  /// terakhir tetap tampil (atau kosong bila belum pernah ada).
  Future<void> _muatDeposit() async {
    try {
      final payments = await widget.lspService.listPayments();
      // Tinggi ujung hanya dibutuhkan bila ada pembayaran
      // on-chain menunggu yang sudah terkonfirmasi sebagian
      // (hitungan x/6). Tanpa itu, jangan bayar panggilan HTTP
      // electrs di tiap muat/timer — itu ikut membuat layar
      // terasa lambat, apalagi timer berjalan tiap 5 detik.
      final butuhTip = payments.any((p) {
        final kind = p.kind;
        return kind is PaymentKind_Onchain &&
            p.status == PaymentStatus.pending &&
            kind.status is! ConfirmationStatus_Unconfirmed;
      });
      final tip = butuhTip ? await _depositProgress.fetchTipHeight() : null;
      if (!mounted) return;
      final outbound = <String, (PaymentStatus, int?)>{};
      for (final payment in payments) {
        final kind = payment.kind;
        if (kind is PaymentKind_Onchain &&
            payment.direction == PaymentDirection.outbound) {
          outbound[kind.txid.hash] = (
            payment.status,
            depositConfirmations(status: kind.status, tipHeight: tip),
          );
        }
      }
      setState(() {
        _pendingDeposits = pendingDeposits(payments, tip);
        _outboundStatus = outbound;
      });
      _syncDepositTimer();
    } catch (_) {
      // Daftar terakhir tetap tampil; percobaan berikutnya dari
      // timer atau refresh manual.
      if (mounted) _syncDepositTimer();
    }
  }

  /// Timer 5 detik selalu jalan selagi layar terbuka (sejalan
  /// layar Terima). Dulu hanya menyala bila sudah ada yang
  /// menunggu konfirmasi — lingkaran ayam-telur: transaksi
  /// mempool baru yang belum diketahui layar tidak pernah
  /// memicu timer, jadi ia baru tampil sesudah refresh manual
  /// (temuan NUX 30 Des 2026). Interval dipendekkan 15 -> 5
  /// detik 2 Jan 2027 bersama pemicu sinkronisasi saat layar
  /// dibuka/refresh ditekan dan interval latar node 25 detik:
  /// timer yang lebih rapat hanya berguna bila datanya segar.
  /// Putaran pertama langsung jalan, berikutnya tiap 5 detik.
  void _syncDepositTimer() {
    if (_depositTimer != null) return;
    _muatDeposit();
    _segarkanSaldoDiam();
    _depositTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _muatDeposit();
      _segarkanSaldoDiam();
    });
  }

  /// Baca ulang saldo tanpa indikator/snackbar (putaran timer).
  Future<void> _segarkanSaldoDiam() async {
    try {
      final overview = await widget.lspService.getOnchainOverview();
      if (!mounted) return;
      setState(() => _overview = overview);
    } catch (_) {
      // Nilai terakhir tetap tampil.
    }
  }

  /// Muat ringkasan saldo + alamat deposit sekali per kunjungan
  /// layar. Alamatnya dari simpanan (lihat
  /// [_alamatTersimpanAtauBaru]) — TIDAK dibuat baru di tiap
  /// kunjungan.
  Future<void> _muat() async {
    try {
      // Saldo dan alamat independen: jalan paralel, bukan
      // berurutan menunggu satu sama lain.
      final (overview, address) = await (
        widget.lspService.getOnchainOverview(),
        _alamatTersimpanAtauBaru(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _address = address;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  /// Alamat yang ditampilkan: simpanan untuk dompet ini bila ada;
  /// bila belum ada, buat SEKALI lewat node lalu simpan. Setiap
  /// panggilan onchainAddress menurunkan alamat BARU dari dompet,
  /// jadi memanggilnya di tiap kunjungan layar membakar alamat
  /// yang belum sempat dipakai — itu yang dihentikan keputusan
  /// NUX 15 Nov 2026. Alamat baru sesudah ini hanya dari tombol
  /// Refresh manual ([_segarkanAlamat]).
  Future<String> _alamatTersimpanAtauBaru() async {
    try {
      final nodeId = await widget.lspService.ownNodeId();
      final stored = await _addressStore.load(nodeId: nodeId);
      if (stored != null) return stored;
      final fresh = await widget.lspService.onchainAddress();
      await _addressStore.save(address: fresh, nodeId: nodeId);
      return fresh;
    } catch (_) {
      // ID node tidak terbaca (node belum jalan dsb.): buat alamat
      // segar untuk tampilan ini tanpa menyimpan — kunjungan
      // berikutnya mengulang dari simpanan lama / baru lagi.
      return widget.lspService.onchainAddress();
    }
  }

  /// Tombol Refresh manual di kartu alamat: buat alamat BARU atas
  /// permintaan user, simpan sebagai alamat tampil, dan tampilkan.
  /// Alamat lama tetap milik dompet yang sama (dana yang telanjur
  /// dikirim ke sana tetap masuk) — yang berganti hanya alamat
  /// yang ditampilkan.
  Future<void> _segarkanAlamat() async {
    if (_refreshingAddress) return;
    setState(() => _refreshingAddress = true);
    try {
      final nodeId = await widget.lspService.ownNodeId();
      final address = await widget.lspService.onchainAddress();
      await _addressStore.save(address: address, nodeId: nodeId);
      if (!mounted) return;
      setState(() => _address = address);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.onchainLoadFailed)));
    } finally {
      if (mounted) setState(() => _refreshingAddress = false);
    }
  }

  /// Riwayat kirim on-chain lokal (tersimpan di HP saja).
  Future<void> _muatRiwayat() async {
    try {
      final nodeId = await widget.lspService.ownNodeId();
      final history = await (widget.historyStore ?? OnchainHistoryStore()).load(
        nodeId: nodeId,
      );
      if (!mounted) return;
      setState(() => _history = history);
      _syncDepositTimer();
    } catch (_) {
      // Riwayat lokal gagal dimuat: daftar terakhir tetap tampil.
    }
  }

  /// Sesudah kembali dari layar Kirim On-chain: muat ulang saldo
  /// otomatis sampai angkanya berubah (node bisa perlu sesaat
  /// menyelaraskan saldo sesudah siaran) — pengguna tidak perlu
  /// menekan refresh manual (temuan NUX 14 Des 2026). Indikator
  /// memuat tampil selama penantian ini.
  Future<void> _segarkanSesudahKirim() async {
    final sebelum = _overview;
    setState(() => _refreshing = true);
    try {
      // Deposit/riwayat cukup sekali di awal penantian, bukan
      // di tiap putaran: enam kali listPayments + HTTP berturut
      // hanya membebani antrean FFI yang sama.
      _muatDeposit();
      _muatRiwayat();
      for (var percobaan = 0; percobaan < 6; percobaan++) {
        try {
          final overview = await widget.lspService.getOnchainOverview();
          if (!mounted) return;
          setState(() => _overview = overview);
          if (sebelum == null ||
              overview.totalSats != sebelum.totalSats ||
              overview.spendableSats != sebelum.spendableSats) {
            break;
          }
        } catch (_) {
          break;
        }
        if (percobaan < 5) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (!mounted) return;
        }
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  /// Sinkronkan dompet ke electrum lalu baca ulang saldo +
  /// deposit. Dipakai saat layar dibuka; gagal-diam penuh
  /// (syncWallets sendiri gagal-diam, bacaan ulang menjaga
  /// nilai terakhir).
  Future<void> _sinkronLaluMuatUlang() async {
    await widget.lspService.syncWallets();
    if (!mounted) return;
    _muatDeposit();
    _segarkanSaldoDiam();
  }

  /// Muat ulang saldo + deposit tertunda. Alamat TIDAK dimuat
  /// ulang: setiap panggilan onchainAddress menurunkan alamat
  /// BARU dari dompet, jadi memuat ulang alamat akan membakar
  /// alamat yang belum sempat dipakai. Refresh manual memicu
  /// sinkronisasi sungguhan dulu (temuan NUX 2 Jan 2027: dulu
  /// refresh hanya membaca ulang data lokal yang bisa berumur
  /// puluhan detik, jadi terasa tidak melakukan apa-apa).
  Future<void> _muatUlangSaldo() async {
    await widget.lspService.syncWallets();
    if (!mounted) return;
    _muatDeposit();
    _muatRiwayat();
    try {
      final overview = await widget.lspService.getOnchainOverview();
      if (!mounted) return;
      setState(() => _overview = overview);
    } catch (_) {
      // Nilai terakhir tetap tampil; kegagalan refresh hanya
      // diberitahukan lewat snackbar.
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.onchainLoadFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.onchainTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loading ? null : _muatUlangSaldo,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _overview == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.onchainLoadFailed),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _muat();
                    },
                    child: Text(l10n.bootFailedRetry),
                  ),
                ],
              ),
            )
          : _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    final overview = _overview!;
    final unit = context.displayUnit.label;
    String amount(BigInt sats) =>
        context.formatWalletAmountNumber(sats * BigInt.from(1000));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kartu total: angka besar, sama seperti angka utama
          // kartu saldo Beranda.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF0A5C42), Color(0xFF062A20)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.onchainTotal,
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Text(
                  '${amount(overview.totalSats)} $unit',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          if (_refreshing) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(color: Color(0xFF34D399)),
            const SizedBox(height: 6),
            Text(
              l10n.onchainRefreshing,
              style: TextStyle(fontSize: 12, color: context.palette.muted),
            ),
          ],
          const SizedBox(height: 14),
          // Baris turunan: hanya yang menambah informasi — porsi
          // yang belum bisa dipakai, dan dana yang masih terkunci
          // jeda pengaman penutupan paksa.
          if (overview.spendableSats != overview.totalSats)
            _row(
              context,
              l10n.balanceSpendable,
              '${amount(overview.spendableSats)} $unit',
            ),
          if (overview.closingSats > BigInt.zero)
            _row(
              context,
              l10n.balanceClosing,
              '≈ ${amount(overview.closingSats)} $unit',
            ),
          if (overview.timelockSats > BigInt.zero)
            _row(
              context,
              l10n.balanceTimelock,
              '${amount(overview.timelockSats)} $unit'
              '${overview.timelockHeight == null ? '' : ' • ${l10n.balanceTimelockUnlocks(overview.timelockHeight!)}'}',
            ),
          // Kirim On-chain: jalan menarik saldo ke alamat luar.
          // Nonaktif bila tidak ada saldo spendable — tombol yang
          // selalu gagal hanya membingungkan.
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: overview.spendableSats <= BigInt.zero
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OnchainSendScreen(
                            lspService: widget.lspService,
                            spendableSats: overview.spendableSats,
                          ),
                        ),
                      );
                      if (!mounted) return;
                      _segarkanSesudahKirim();
                    },
              icon: const Icon(Icons.arrow_upward_rounded),
              label: Text(l10n.onchainSendButton),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          // Deposit yang belum mencapai 6/6 — satu baris
          // per deposit, dengan progres x/6. Bagian ini HILANG
          // seluruhnya bila tidak ada deposit tertunda (tanpa
          // pesan keadaan kosong): deposit yang mencapai 6/6
          // berstatus Succeeded dan catatan riwayatnya yang
          // tersisa.
          if (_pendingDeposits.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              l10n.onchainPendingTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.palette.label,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.onchainPendingHint,
              style: TextStyle(fontSize: 12, color: context.palette.muted),
            ),
            const SizedBox(height: 8),
            for (final deposit in _pendingDeposits)
              _depositCard(context, deposit, amount),
            const SizedBox(height: 6),
          ],
          if (_address != null) ...[
            const SizedBox(height: 14),
            Text(
              l10n.onchainAddress,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.palette.label,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.palette.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _address!,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.palette.label,
                      ),
                    ),
                  ),
                  // Refresh manual: satu-satunya jalan membuat alamat
                  // baru — keputusan di tangan user, bukan otomatis
                  // tiap buka menu (keputusan NUX 15 Nov 2026).
                  // Tombol refresh di AppBar hanya memuat ulang
                  // SALDO dan sengaja tidak menyentuh alamat.
                  IconButton(
                    tooltip: l10n.onchainNewAddress,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Color(0xFF34D399),
                    ),
                    onPressed: _refreshingAddress ? null : _segarkanAlamat,
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy, color: Color(0xFF34D399)),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _address!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.onchainCopied)),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.onchainAddressHint,
              style: TextStyle(fontSize: 12, color: context.palette.muted),
            ),
          ],

          // Riwayat kirim on-chain lokal di HP (permintaan NUX
          // 14 Des 2026): daftar di bagian bawah layar. Status
          // konfirmasi dibaca dari riwayat node, bukan disimpan.
          const SizedBox(height: 22),
          Text(
            l10n.onchainHistoryTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.palette.label,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.onchainHistoryHint,
            style: TextStyle(fontSize: 12, color: context.palette.muted),
          ),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            Text(
              l10n.onchainHistoryEmpty,
              style: TextStyle(fontSize: 12.5, color: context.palette.muted),
            )
          else
            for (final record in _history)
              _historyCard(context, record, amount),
        ],
      ),
    );
  }

  String _historyStatusText(BuildContext context, OnchainSendRecord record) {
    final l10n = context.l10n;
    final info = _outboundStatus[record.txid];
    if (info == null) return l10n.onchainHistoryWaiting;
    final (status, confirmations) = info;
    return switch (status) {
      PaymentStatus.succeeded => l10n.onchainHistoryDone,
      PaymentStatus.failed => l10n.onchainHistoryFailed,
      PaymentStatus.pending =>
        (confirmations == null || confirmations == 0)
            ? l10n.onchainHistoryWaiting
            : l10n.onchainDepositConfirmations(
                confirmations,
                depositConfirmationsRequired,
              ),
    };
  }

  String _formatWaktu(int sentAtMs) {
    final t = DateTime.fromMillisecondsSinceEpoch(sentAtMs).toLocal();
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(t.day)}/${dua(t.month)}/${t.year} '
        '${dua(t.hour)}:${dua(t.minute)}';
  }

  void _showHistoryDetail(
    BuildContext context,
    OnchainSendRecord record,
    String Function(BigInt) amount,
  ) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.onchainHistoryTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '-${amount(record.amountSats)} ${context.displayUnit.label}'
              '${record.sendAll ? ' (${l10n.onchainSendAll})' : ''}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(_historyStatusText(context, record)),
            Text(
              _formatWaktu(record.sentAtMs),
              style: TextStyle(color: context.palette.muted),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.onchainSendAddressLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.palette.muted,
              ),
            ),
            SelectableText(
              record.address,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.onchainSendTxid,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.palette.muted,
              ),
            ),
            SelectableText(
              record.txid,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _copyTxid(record.txid);
              Navigator.pop(dialogContext);
            },
            child: Text(l10n.onchainHistoryCopyTxid),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.onchainSendBack),
          ),
        ],
      ),
    );
  }

  Widget _historyCard(
    BuildContext context,
    OnchainSendRecord record,
    String Function(BigInt) amount,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showHistoryDetail(context, record, amount),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '-${amount(record.amountSats)} ${context.displayUnit.label}',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: context.palette.label,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_historyStatusText(context, record)} • '
                '${_formatWaktu(record.sentAtMs)}',
                style: TextStyle(fontSize: 12, color: context.palette.muted),
              ),
              const SizedBox(height: 4),
              Text(
                record.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Salin txid deposit (pola yang sama dengan baris txid kartu
  /// channel): teks maupun ikon bisa diketuk.
  void _copyTxid(String txid) {
    Clipboard.setData(ClipboardData(text: txid));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.txCopied)));
  }

  /// Kartu satu deposit tertunda: jumlah, progres konfirmasi
  /// x/6 + batang progres, dan txid (ketuk untuk salin).
  ///
  /// Seluruhnya Column mengikuti [_row]: jumlah dan teks
  /// progres masing-masing di barisnya sendiri — teks progres
  /// terpanjang ("0/6 — menunggu blok pertama") berdampingan
  /// dengan jumlah dalam satu Row meluber 49dp pada lebar 360
  /// (ditemukan tes widget). txid 64 karakter juga tidak pernah
  /// masuk satu baris Row tanpa meluber.
  Widget _depositCard(
    BuildContext context,
    PendingDeposit deposit,
    String Function(BigInt) amount,
  ) {
    final l10n = context.l10n;
    final confirmations = deposit.confirmations;
    final progressText = confirmations == null
        ? l10n.onchainDepositConfirmationsUnknown
        : confirmations == 0
        ? l10n.onchainDepositWaitingFirst(depositConfirmationsRequired)
        : l10n.onchainDepositConfirmations(
            confirmations,
            depositConfirmationsRequired,
          );
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '+${amount(deposit.amountSats)} ${context.displayUnit.label}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.palette.label,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            progressText,
            style: TextStyle(fontSize: 12, color: context.palette.muted),
          ),
          if (confirmations != null) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: confirmations / depositConfirmationsRequired,
              backgroundColor: context.palette.border,
              color: const Color(0xFF34D399),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _copyTxid(deposit.txid),
                  child: Text(
                    deposit.txid,
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _copyTxid(deposit.txid),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: context.palette.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kartu keterangan (rincian saldo): label di atas, nilai di
  /// bawah — Column, bukan Row. Bentuk Row sebelumnya membuat
  /// LABEL yang menumpuk vertikal, bukan nilai: nilai (tanpa
  /// flex) diukur duluan dengan lebar intrinsik penuhnya
  /// (~484dp untuk "jumlah • terbuka ~blok N"), sehingga label
  /// Expanded hanya kebagian lebar 0 dan menumpuk kata-per-kata
  /// setinggi 320dp, sementara nilai tetap satu baris horizontal
  /// dan meluber 247dp ke kanan kartu (diukur dari bentuk Row
  /// lama pada HP 320; koreksi NUX 13 Nov — laporan pertama
  /// Strider sempat tertukar menyebut nilai yang menumpuk).
  /// Dalam Column kedua teks memakai lebar penuh kartu dan hanya
  /// terlipat di batas kata. Bentuknya sengaja mengikuti kartu
  /// total di atas (label kecil di atas, angka di bawah) supaya
  /// satu bahasa visual.
  Widget _row(BuildContext context, String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: context.palette.muted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: context.palette.label,
            ),
          ),
        ],
      ),
    );
  }
}
