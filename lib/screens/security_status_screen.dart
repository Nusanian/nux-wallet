import 'dart:async';

import 'package:flutter/material.dart';

import '../locale_controller.dart';
import '../services/channel_safety.dart';
import '../services/lsp_service.dart';
import '../theme.dart';
import '../unit_controller.dart';
import 'backup_screen.dart';
import 'move_phone_screen.dart';

/// Layar Status Keamanan — jawaban permanen atas pertanyaan
/// "uangku aman di mana saja" (lapis pencegahan rancangan
/// pemulihan channel §6, untuk seluruh pengguna ELNUX).
///
/// Dua angka hidup dari node:
/// - **Terlindungi frasa**: saldo on-chain — kembali hanya
///   dengan frasa backup bila aplikasi dihapus/HP hilang.
/// - **Hanya di HP ini**: saldo channel Lightning — frasa
///   tidak mengembalikannya; aman selama aplikasi tidak
///   dihapus dan user tidak ganti HP tanpa tutup channel dulu.
///
/// Dana tutup paksa yang masih terkunci jeda pengaman tampil
/// sebagai baris ketiga bila ada: ia belum menjadi UTXO
/// dompet dan belum terlindungi frasa. Dompet legacy tanpa
/// frasa mendapat teks jujur berbeda: tidak ada perlindungan
/// frasa sama sekali.
///
/// Tombol Pulihkan Saldo Channel membuka layar pemulihan
/// (deteksi channel yatim + sapuan lokal, rancangan §4).
class SecurityStatusScreen extends StatefulWidget {
  final LspService lspService;

  /// Kata frasa dompet ini; null bila dompet legacy.
  final List<String>? mnemonicWords;
  final bool legacyWallet;

  /// Buka layar Pemulihan Saldo Channel.
  final VoidCallback? onRecover;

  const SecurityStatusScreen({
    super.key,
    required this.lspService,
    required this.mnemonicWords,
    required this.legacyWallet,
    this.onRecover,
  });

  @override
  State<SecurityStatusScreen> createState() => _SecurityStatusScreenState();
}

class _SecurityStatusScreenState extends State<SecurityStatusScreen> {
  OnchainOverview? _overview;
  BigInt? _lightningMsat;
  bool _loading = true;
  bool _nodeDown = false;
  bool _loadFailed = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
    // Angka hidup: segarkan berkala seperti poll Beranda,
    // supaya layar tidak menampilkan angka basi.
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!widget.lspService.isRunning) {
      if (mounted && _overview == null) {
        setState(() {
          _loading = false;
          _nodeDown = true;
          _loadFailed = false;
        });
      }
      return;
    }
    try {
      final overview = await widget.lspService.getOnchainOverview();
      final lightning = await widget.lspService.getLightningBalance();
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _lightningMsat = lightning;
        _loading = false;
        _nodeDown = false;
        _loadFailed = false;
      });
    } catch (_) {
      // Kegagalan baca tidak mengosongkan angka terakhir yang
      // berhasil dibaca; hanya muatan pertama yang gagal
      // menampilkan keadaan gagal.
      if (mounted && _overview == null) {
        setState(() {
          _loading = false;
          _nodeDown = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _viewPhrase() async {
    final words = widget.mnemonicWords;
    if (words == null) return;
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BackupScreen(mnemonic: words)),
    );
    // Melihat + mencentang di layar Backup dihitung verifikasi
    // frasa untuk alur Pindah HP dengan Aman.
    if (confirmed == true) {
      try {
        final nodeId = await widget.lspService.ownNodeId();
        await ChannelSafetyStore().markPhraseVerified(nodeId);
      } catch (_) {
        // Node belum jalan: verifikasi cukup diulang nanti.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.securityTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_overview == null)
              _unavailableCard(context)
            else
              ..._amountCards(context),
            const SizedBox(height: 20),
            if (widget.mnemonicWords != null) ...[
              OutlinedButton.icon(
                onPressed: _viewPhrase,
                icon: const Icon(
                  Icons.key_rounded,
                  color: Color(0xFF34D399),
                  size: 18,
                ),
                label: Text(
                  context.l10n.securityViewPhrase,
                  style: const TextStyle(color: Color(0xFF34D399)),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: const Color(0xFF34D399).withValues(alpha: 0.3),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MovePhoneScreen(
                      lspService: widget.lspService,
                      mnemonicWords: widget.mnemonicWords,
                      legacyWallet: widget.legacyWallet,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(
                context.l10n.movePhoneTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.onRecover,
              icon: const Icon(
                Icons.savings_rounded,
                color: Color(0xFF34D399),
                size: 18,
              ),
              label: Text(
                context.l10n.recoveryTitle,
                style: const TextStyle(color: Color(0xFF34D399)),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: const Color(0xFF34D399).withValues(alpha: 0.3),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.recoverySubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: context.palette.muted),
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.movePhoneSubtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: context.palette.muted),
            ),
          ],
        ),
      ),
    );
  }

  /// Keadaan angka belum bisa dibaca: jujur, bukan nol palsu.
  Widget _unavailableCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _loadFailed && !_nodeDown
                ? context.l10n.securityLoadFailed
                : context.l10n.securityNodeDown,
            style: TextStyle(
              fontSize: 13.5,
              color: context.palette.secondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: const Color(0xFF34D399).withValues(alpha: 0.3),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              context.l10n.safetyRetry,
              style: const TextStyle(color: Color(0xFF34D399)),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _amountCards(BuildContext context) {
    final overview = _overview!;
    final onchainMsat = overview.totalSats * BigInt.from(1000);
    final lightningMsat = _lightningMsat ?? BigInt.zero;
    final timelockMsat = overview.timelockSats * BigInt.from(1000);
    final cards = <Widget>[];

    if (widget.legacyWallet) {
      // Legacy: tidak ada perlindungan frasa sama sekali;
      // seluruh saldo hanya hidup di HP ini.
      cards.add(
        _card(
          context,
          icon: Icons.shield_outlined,
          iconColor: const Color(0xFFF59E0B),
          title: context.l10n.securityProtectedTitle,
          amount: null,
          body: context.l10n.securityLegacyProtectedBody,
        ),
      );
      cards.add(const SizedBox(height: 12));
      cards.add(
        _card(
          context,
          icon: Icons.phone_android_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: context.l10n.securityPhoneOnlyTitle,
          amount: context.formatWalletAmount(onchainMsat + lightningMsat),
          body:
              '${context.l10n.securityOnchainLine(context.formatWalletAmount(onchainMsat))}\n'
              '${context.l10n.securityChannelLine(context.formatWalletAmount(lightningMsat))}\n\n'
              '${context.l10n.securityLegacyAdvice}',
        ),
      );
    } else {
      cards.add(
        _card(
          context,
          icon: Icons.shield_rounded,
          iconColor: const Color(0xFF34D399),
          title: context.l10n.securityProtectedTitle,
          amount: context.formatWalletAmount(onchainMsat),
          body: context.l10n.securityProtectedBody,
        ),
      );
      cards.add(const SizedBox(height: 12));
      cards.add(
        _card(
          context,
          icon: Icons.phone_android_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: context.l10n.securityPhoneOnlyTitle,
          amount: context.formatWalletAmount(lightningMsat),
          body: context.l10n.securityPhoneOnlyBody,
        ),
      );
    }

    if (overview.closingSats > BigInt.zero) {
      cards.add(const SizedBox(height: 12));
      cards.add(
        _card(
          context,
          icon: Icons.hourglass_top_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: context.l10n.securityClosingTitle,
          amount: '≈ ${context.formatWalletAmount(overview.closingSats * BigInt.from(1000))}',
          body: context.l10n.securityClosingBody,
        ),
      );
    }
    if (overview.timelockSats > BigInt.zero) {
      cards.add(const SizedBox(height: 12));
      cards.add(
        _card(
          context,
          icon: Icons.lock_clock_rounded,
          iconColor: const Color(0xFFF59E0B),
          title: context.l10n.securityTimelockTitle,
          amount: context.formatWalletAmount(timelockMsat),
          body: overview.timelockHeight != null
              ? context.l10n.securityTimelockBody(overview.timelockHeight!)
              : context.l10n.securityTimelockBodyNoHeight,
        ),
      );
    }
    return cards;
  }

  Widget _card(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String? amount,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [
                      iconColor.withValues(alpha: 0.25),
                      iconColor.withValues(alpha: 0.08),
                    ],
                  ),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (amount != null) ...[
            const SizedBox(height: 12),
            Text(
              amount,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 13,
              color: context.palette.secondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
