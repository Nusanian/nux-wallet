import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ldk_node/src/generated/api/types.dart';
import 'package:vibration/vibration.dart';

import '../locale_controller.dart';
import '../services/channel_safety.dart';
import '../services/lsp_service.dart';
import '../services/opening_paths_store.dart';
import '../theme.dart';
import '../unit_controller.dart';
import 'backup_screen.dart';
import 'channels_screen.dart' show cappedConfirmations;

/// Alur "Pindah HP dengan Aman" — checklist terpandu lapis
/// pencegahan (rancangan pemulihan channel §6, untuk seluruh
/// pengguna ELNUX): tutup semua channel kooperatif, tunggu
/// dana masuk on-chain, verifikasi frasa, baru aman hapus /
/// ganti HP.
///
/// Keadaan tiap langkah diturunkan dari node/rantai setiap
/// layar dibuka dan disegarkan berkala — bukan bendera lokal
/// yang bisa bohong. Satu-satunya tanda lokal adalah frasa
/// terverifikasi (diikat ke Node ID dompet ini). Layar
/// selesai hanya tampil bila nol channel di daftar node,
/// tidak ada dana terkunci jeda pengaman, dan frasa
/// terverifikasi.
///
/// Penutupan di sini selalu kerja sama. Bila lawan tidak
/// terjangkau, user diarahkan ke Kelola Channel untuk pilihan
/// tutup paksa beserta penjelasan akibatnya — alur pindah HP
/// tidak menyembunyikan keputusan sepihak itu di checklist.
class MovePhoneScreen extends StatefulWidget {
  final LspService lspService;

  /// Kata frasa dompet ini; null bila dompet legacy.
  final List<String>? mnemonicWords;
  final bool legacyWallet;

  const MovePhoneScreen({
    super.key,
    required this.lspService,
    required this.mnemonicWords,
    required this.legacyWallet,
  });

  @override
  State<MovePhoneScreen> createState() => _MovePhoneScreenState();
}

class _MovePhoneScreenState extends State<MovePhoneScreen> {
  List<ChannelDetails>? _channels;
  OnchainOverview? _overview;
  bool _phraseVerified = false;
  bool _loading = true;
  bool _nodeDown = false;
  bool _loadFailed = false;
  bool _closing = false;
  Timer? _pollTimer;

  /// Channel yang penutupannya dimulai dari layar ini —
  /// hanya untuk label "Menutup…" selama channel masih di
  /// daftar. Kriteria selesai tidak memakai himpunan ini;
  /// ia murni dari daftar channel node.
  final Set<String> _closingIds = {};

  /// Pengingat Beranda sudah dinyalakan pada sesi layar ini —
  /// penulisan bendera cukup sekali, bukan tiap poll.
  bool _moveReminderMarked = false;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!widget.lspService.isRunning) {
      if (mounted && _channels == null) {
        setState(() {
          _loading = false;
          _nodeDown = true;
          _loadFailed = false;
        });
      }
      return;
    }
    try {
      final channels = await widget.lspService.listChannels();
      final overview = await widget.lspService.getOnchainOverview();
      var verified = false;
      if (!widget.legacyWallet) {
        try {
          final nodeId = await widget.lspService.ownNodeId();
          verified = await ChannelSafetyStore().phraseVerifiedFor(nodeId);
        } catch (_) {
          verified = false;
        }
      }
      if (!mounted) return;
      // Pangkas label menutup untuk channel yang sudah
      // meninggalkan daftar node.
      final liveIds = channels
          .map((ch) => userChannelIdHex(ch.userChannelId))
          .toSet();
      _closingIds.removeWhere((id) => !liveIds.contains(id));
      setState(() {
        _channels = channels;
        _overview = overview;
        _phraseVerified = verified;
        _loading = false;
        _nodeDown = false;
        _loadFailed = false;
      });
      // Pengingat Beranda mengikuti keadaan terbukti: selesai
      // memadamkannya; dana jeda pengaman yang menunggu
      // menyalakannya (alur jelas sedang berlangsung).
      final status = movePhoneStatus(
        channelCount: channels.length,
        timelockSats: overview.timelockSats,
        closingSats: overview.closingSats,
        phraseVerified: verified,
        legacyWallet: widget.legacyWallet,
      );
      if (status.allDone) {
        _moveReminderMarked = false;
        unawaited(ChannelSafetyStore().clearMoveInProgress());
      } else if (overview.timelockSats > BigInt.zero ||
          overview.closingSats > BigInt.zero) {
        _markMoveInProgressOnce();
      }
    } catch (_) {
      if (mounted && _channels == null) {
        setState(() {
          _loading = false;
          _nodeDown = false;
          _loadFailed = true;
        });
      }
    }
  }

  /// Nyalakan pengingat Beranda sekali per sesi layar ini:
  /// penutupan sudah dimulai, jadi buka aplikasi berikutnya
  /// wajib mengingatkan selama alur belum selesai.
  void _markMoveInProgressOnce() {
    if (_moveReminderMarked) return;
    _moveReminderMarked = true;
    unawaited(ChannelSafetyStore().markMoveInProgress());
  }

  MovePhoneStatus get _status => movePhoneStatus(
    channelCount: _channels?.length ?? 0,
    timelockSats: _overview?.timelockSats ?? BigInt.zero,
    closingSats: _overview?.closingSats ?? BigInt.zero,
    phraseVerified: _phraseVerified,
    legacyWallet: widget.legacyWallet,
  );

  /// Getar singkat saat dialog konfirmasi penutupan muncul —
  /// pola yang sama dengan konfirmasi Bayar di layar Kirim.
  Future<void> _vibrateConfirm() async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(duration: 150);
      }
    } catch (_) {
      // Tanpa getar pun konfirmasi tetap jalan.
    }
  }

  String _channelStatus(ChannelDetails ch) {
    final l10n = context.l10n;
    if (_closingIds.contains(userChannelIdHex(ch.userChannelId))) {
      return l10n.channelStatusClosing;
    }
    if (!ch.isChannelReady) {
      final conf = ch.confirmations;
      final req = ch.confirmationsRequired;
      if (conf != null && req != null) {
        final shown = cappedConfirmations(conf, req);
        return '${l10n.channelStatusPending} • '
            '${l10n.offlineConfirmations} $shown/$req';
      }
      return l10n.channelStatusPending;
    }
    return ch.isUsable ? l10n.channelStatusReady : l10n.channelStatusPeerDown;
  }

  bool _canClose(ChannelDetails ch) =>
      ch.isChannelReady &&
      !_closingIds.contains(userChannelIdHex(ch.userChannelId));

  Future<bool> _confirmClose({
    required String title,
    required String body,
  }) async {
    await _vibrateConfirm();
    if (!mounted) return false;
    final jadi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: ctx.palette.border),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        content: Text(
          body,
          style: TextStyle(
            fontSize: 13.5,
            color: ctx.palette.secondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              ctx.l10n.cancel,
              style: TextStyle(color: ctx.palette.secondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: Text(ctx.l10n.closeChannelButton),
          ),
        ],
      ),
    );
    return jadi == true;
  }

  Future<void> _closeOne(ChannelDetails ch) async {
    if (_closing) return;
    final saldo = context.formatWalletAmount(countedChannelBalanceMsat(ch));
    final jadi = await _confirmClose(
      title: context.l10n.closeChannelTitle,
      body: context.l10n.closeChannelBody(saldo),
    );
    if (!jadi || !mounted) return;
    setState(() => _closing = true);
    try {
      await widget.lspService.closeChannel(ch);
      _closingIds.add(userChannelIdHex(ch.userChannelId));
      _markMoveInProgressOnce();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.closeChannelStarted)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.moveCloseFailed)));
    } finally {
      if (mounted) setState(() => _closing = false);
    }
    await _load();
  }

  Future<void> _closeAll(List<ChannelDetails> ready) async {
    if (_closing || ready.isEmpty) return;
    var totalMsat = BigInt.zero;
    for (final ch in ready) {
      totalMsat += countedChannelBalanceMsat(ch);
    }
    final jadi = await _confirmClose(
      title: context.l10n.moveCloseAllConfirmTitle,
      body: context.l10n.moveCloseAllConfirmBody(
        ready.length,
        context.formatWalletAmount(totalMsat),
      ),
    );
    if (!jadi || !mounted) return;
    setState(() => _closing = true);
    var started = 0;
    var failed = 0;
    for (final ch in ready) {
      try {
        await widget.lspService.closeChannel(ch);
        _closingIds.add(userChannelIdHex(ch.userChannelId));
        started++;
      } catch (_) {
        failed++;
      }
    }
    if (started > 0) _markMoveInProgressOnce();
    if (!mounted) return;
    setState(() => _closing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? context.l10n.closeChannelStarted
              : context.l10n.moveCloseFailed,
        ),
      ),
    );
    if (started > 0) await _load();
  }

  Future<void> _verifyPhrase() async {
    final words = widget.mnemonicWords;
    if (words == null) return;
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BackupScreen(mnemonic: words)),
    );
    if (confirmed != true) return;
    try {
      final nodeId = await widget.lspService.ownNodeId();
      await ChannelSafetyStore().markPhraseVerified(nodeId);
    } catch (_) {
      // Node belum jalan: tanda tidak tersimpan, user
      // memverifikasi ulang saat node menyala.
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.movePhoneTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                context.l10n.movePhoneIntro,
                style: TextStyle(
                  fontSize: 13,
                  color: context.palette.label,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_channels == null)
              _unavailableCard(context)
            else
              ..._steps(context),
          ],
        ),
      ),
    );
  }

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

  List<Widget> _steps(BuildContext context) {
    final status = _status;
    final channels = _channels!;
    final ready = channels.where(_canClose).toList();
    return [
      _stepCard(
        context,
        number: 1,
        done: status.channelsDone,
        title: context.l10n.moveStepCloseTitle,
        body: status.channelsDone
            ? context.l10n.moveStepCloseDone
            : context.l10n.moveStepCloseBody,
        children: [
          for (final ch in channels) _channelRow(context, ch),
          if (ready.length >= 2) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _closing ? null : () => _closeAll(ready),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                context.l10n.moveCloseAll,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 12),
      _stepCard(
        context,
        number: 2,
        done: status.waitingDone,
        title: context.l10n.moveStepWaitTitle,
        body: status.waitingDone
            ? context.l10n.moveStepWaitDone
            : [
                context.l10n.moveStepWaitBody,
                // Mining terjadwal di kedua jaringan: jangan
                // janjikan penantian cepat.
                context.l10n.moveStepWaitScheduledNote,
                if ((_overview?.timelockSats ?? BigInt.zero) > BigInt.zero)
                  _overview!.timelockHeight != null
                      ? context.l10n.moveTimelockLine(
                          context.formatWalletAmount(
                            _overview!.timelockSats * BigInt.from(1000),
                          ),
                          _overview!.timelockHeight!,
                        )
                      : context.l10n.moveTimelockLineNoHeight(
                          context.formatWalletAmount(
                            _overview!.timelockSats * BigInt.from(1000),
                          ),
                        ),
              ].join('\n\n'),
        children: const [],
      ),
      const SizedBox(height: 12),
      _stepCard(
        context,
        number: 3,
        done: status.phraseDone,
        title: context.l10n.moveStepPhraseTitle,
        body: widget.legacyWallet
            ? context.l10n.moveLegacyPhraseBody
            : status.phraseDone
            ? context.l10n.moveStepPhraseDone
            : context.l10n.moveStepPhraseBody,
        children: [
          if (!widget.legacyWallet && !status.phraseDone) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _verifyPhrase,
              icon: const Icon(
                Icons.key_rounded,
                color: Color(0xFF34D399),
                size: 18,
              ),
              label: Text(
                context.l10n.moveStepPhraseButton,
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
          ],
        ],
      ),
      const SizedBox(height: 12),
      _stepCard(
        context,
        number: 4,
        done: status.allDone,
        title: context.l10n.moveStepDoneTitle,
        body: status.allDone
            ? context.l10n.moveStepDoneBody
            : context.l10n.moveStepDonePending,
        highlight: status.allDone,
        children: const [],
      ),
    ];
  }

  Widget _channelRow(BuildContext context, ChannelDetails ch) {
    final canClose = _canClose(ch);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.l10n.channelYourBalance} '
                  '${context.formatWalletAmount(countedChannelBalanceMsat(ch))}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _channelStatus(ch),
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
              ],
            ),
          ),
          if (canClose)
            OutlinedButton(
              onPressed: _closing ? null : () => _closeOne(ch),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: BorderSide(
                  color: Colors.redAccent.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(context.l10n.closeChannelButton),
            ),
        ],
      ),
    );
  }

  Widget _stepCard(
    BuildContext context, {
    required int number,
    required bool done,
    required String title,
    required String body,
    bool highlight = false,
    required List<Widget> children,
  }) {
    final accent = done ? const Color(0xFF10B981) : context.palette.muted;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFF10B981).withValues(alpha: 0.12)
            : context.palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight
              ? const Color(0xFF10B981).withValues(alpha: 0.45)
              : context.palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.18),
                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                ),
                child: Center(
                  child: done
                      ? Icon(Icons.check_rounded, size: 18, color: accent)
                      : Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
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
            body,
            style: TextStyle(
              fontSize: 13,
              color: context.palette.secondary,
              height: 1.4,
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
