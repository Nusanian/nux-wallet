import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../locale_controller.dart';
import '../services/channel_recovery_service.dart';
import '../services/recovery_sweep.dart';
import '../theme.dart';
import '../unit_controller.dart';
import '../utils/friendly_error.dart';

/// Layar Pemulihan Saldo Channel (rancangan §4.1): periksa
/// channel yatim, tampilkan keadaan jujur per channel, dan
/// sapu yang siap ke dompet on-chain user sesudah konfirmasi.
///
/// Layar adalah kebenaran: menunggu ditampilkan sebagai
/// menunggu (mining terjadwal bisa berhari-hari), keberhasilan
/// hanya sesudah sapuan disiarkan, dan angka yang dijanjikan
/// adalah jumlah bersih sesudah fee.
class ChannelRecoveryScreen extends StatefulWidget {
  final ChannelRecoveryService? recoveryService;

  /// Node ID dompet ini (publik) untuk deteksi bertanda tangan.
  final Future<String> Function() nodeIdLoader;

  /// Alamat on-chain segar dompet user sendiri (tujuan sapuan).
  final Future<String> Function() destAddressLoader;

  final bool legacyWallet;
  final bool isOfficialLsp;

  /// Hasil deteksi awal dari Beranda (kartu saldo ditemukan),
  /// bila ada — layar tetap bisa memeriksa ulang.
  final List<OrphanChannel>? initialChannels;

  const ChannelRecoveryScreen({
    super.key,
    required this.recoveryService,
    required this.nodeIdLoader,
    required this.destAddressLoader,
    required this.legacyWallet,
    required this.isOfficialLsp,
    this.initialChannels,
  });

  @override
  State<ChannelRecoveryScreen> createState() => _ChannelRecoveryScreenState();
}

class _ChannelRecoveryScreenState extends State<ChannelRecoveryScreen> {
  List<OrphanChannel>? _channels;
  bool _checking = false;
  bool _sweeping = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _channels = widget.initialChannels;
    if (_channels == null &&
        !widget.legacyWallet &&
        widget.isOfficialLsp &&
        widget.recoveryService != null) {
      _check();
    }
  }

  String _fmt(int nusan) =>
      context.formatWalletAmount(BigInt.from(nusan) * BigInt.from(1000));

  Future<void> _check() async {
    final service = widget.recoveryService;
    if (service == null || _checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final nodeId = await widget.nodeIdLoader();
      final channels = await service.detectAndEnrich(nodeId);
      if (!mounted) return;
      setState(() => _channels = channels);
    } on RecoveryException catch (e) {
      if (!mounted) return;
      setState(() => _error = _recoveryErrorText(e.code));
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = friendlyError(
          e,
          fallback: context.l10n.recoveryErrorGeneric,
          l10n: context.l10n,
        ),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String _recoveryErrorText(String code) {
    switch (code) {
      case 'jaringan':
      case 'rate_limited':
        return context.l10n.recoveryErrorNetwork;
      case 'lsp_tidak_terjangkau':
      case 'ctrl_error':
      case 'electrs_tidak_terjangkau':
      case 'electrs_error':
        return context.l10n.recoveryErrorServer;
      case 'legacy':
        return context.l10n.recoveryLegacy;
      case 'lsp_kustom':
        return context.l10n.recoveryCustomLsp;
      default:
        return context.l10n.recoveryErrorGeneric;
    }
  }

  String _stateText(RecoveryChannelState state) {
    switch (state) {
      case RecoveryChannelState.open:
        return context.l10n.recoveryStateOpen;
      case RecoveryChannelState.waitingCloseTx:
        return context.l10n.recoveryStateWaitingClose;
      case RecoveryChannelState.waitingConfirmation:
        return context.l10n.recoveryStateWaitingConfirmation;
      case RecoveryChannelState.ready:
        return context.l10n.recoveryStateReady;
      case RecoveryChannelState.tooSmall:
        return context.l10n.recoveryStateTooSmall;
      case RecoveryChannelState.alreadySwept:
        return context.l10n.recoveryStateAlreadySwept;
      case RecoveryChannelState.broadcast:
        return context.l10n.recoveryStateBroadcast;
      case RecoveryChannelState.unverified:
        return context.l10n.recoveryStateUnverified;
    }
  }

  Future<void> _confirmAndSweep(List<OrphanChannel> targets) async {
    final service = widget.recoveryService;
    if (service == null || targets.isEmpty || _sweeping) return;
    final totalNet = targets.fold<int>(0, (sum, c) => sum + c.netNusan);
    final totalFee = recoverySweepFeeNusan * targets.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: ctx.palette.border),
        ),
        title: Text(
          context.l10n.recoveryConfirmTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          context.l10n.recoveryConfirmBody(_fmt(totalNet), _fmt(totalFee)),
          style: TextStyle(
            fontSize: 13.5,
            color: ctx.palette.secondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.recoveryCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
            ),
            child: Text(context.l10n.recoveryConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _sweeping = true;
      _error = null;
    });
    try {
      final dest = await widget.destAddressLoader();
      final updated = List<OrphanChannel>.from(_channels ?? const []);
      for (final target in targets) {
        final result = await service.sweep(target, destAddress: dest);
        final i = updated.indexWhere((c) => c.channelId == target.channelId);
        if (i >= 0) updated[i] = result;
        if (mounted) setState(() => _channels = List.from(updated));
      }
    } on RecoveryException catch (e) {
      if (mounted) setState(() => _error = _recoveryErrorText(e.code));
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = friendlyError(
            e,
            fallback: context.l10n.recoveryErrorGeneric,
            l10n: context.l10n,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sweeping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final channels = _channels;
    final ready = (channels ?? const <OrphanChannel>[])
        .where((c) => c.state == RecoveryChannelState.ready)
        .toList();
    final totalNet = ready.fold<int>(0, (sum, c) => sum + c.netNusan);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.recoveryTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.recoveryIntro,
              style: TextStyle(
                fontSize: 13.5,
                color: context.palette.secondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.shield_rounded,
                    color: context.palette.warningIcon,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.l10n.recoveryAntiScam,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.palette.warningText,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (widget.legacyWallet)
              _infoCard(context.l10n.recoveryLegacy)
            else if (!widget.isOfficialLsp)
              _infoCard(context.l10n.recoveryCustomLsp)
            else ...[
              if (_checking)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 14),
                      Text(
                        context.l10n.recoveryChecking,
                        style: TextStyle(color: context.palette.secondary),
                      ),
                    ],
                  ),
                )
              else if (_error != null) ...[
                _infoCard(_error!),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _check,
                  child: Text(context.l10n.recoveryRetry),
                ),
              ] else if (channels == null || channels.isEmpty)
                _infoCard(context.l10n.recoveryNotFound)
              else ...[
                for (final channel in channels) ...[
                  _channelCard(channel),
                  const SizedBox(height: 12),
                ],
                if (ready.length > 1) ...[
                  Text(
                    context.l10n.recoveryTotalLine(_fmt(totalNet)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _sweeping ? null : () => _confirmAndSweep(ready),
                    icon: const Icon(Icons.savings_rounded, size: 18),
                    label: Text(
                      context.l10n.recoverySweepAllButton,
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
                ],
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: (_checking || _sweeping) ? null : _check,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(context.l10n.recoveryCheckButton),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          color: context.palette.secondary,
          height: 1.45,
        ),
      ),
    );
  }

  Widget _channelCard(OrphanChannel channel) {
    final isReady = channel.state == RecoveryChannelState.ready;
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
            context.l10n.recoveryAmountLine(_fmt(channel.displayValueNusan)),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _stateText(channel.state),
            style: TextStyle(
              fontSize: 13,
              color: context.palette.secondary,
              height: 1.4,
            ),
          ),
          if (isReady) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.recoveryFeeLine(_fmt(recoverySweepFeeNusan)),
              style: TextStyle(fontSize: 13, color: context.palette.secondary),
            ),
            Text(
              context.l10n.recoveryNetLine(_fmt(channel.netNusan)),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _sweeping ? null : () => _confirmAndSweep([channel]),
              icon: const Icon(Icons.savings_rounded, size: 18),
              label: Text(context.l10n.recoverySweepButton),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
          if (channel.state == RecoveryChannelState.broadcast) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.recoveryDoneLine,
              style: TextStyle(
                fontSize: 13,
                color: context.palette.secondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
