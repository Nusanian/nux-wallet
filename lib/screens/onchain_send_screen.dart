import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

import '../config.dart';
import '../locale_controller.dart';
import '../services/fee_estimate.dart';
import '../services/lsp_service.dart';
import '../services/onchain_history_store.dart';
import '../services/onchain_send.dart';
import '../theme.dart';
import '../unit_controller.dart';
import '../utils/amount_input.dart';
import '../utils/format.dart';
import '../utils/friendly_error.dart';
import 'scan_screen.dart';

/// Layar Kirim On-chain — menarik saldo dompet on-chain ke
/// alamat luar. Sebelum layar ini ada, saldo hasil tutup
/// channel/pemulihan hanya bisa dipakai membuka channel;
/// pengguna bertanya cara menariknya dan jawabannya memang
/// belum ada (temuan lapangan 13 Des 2026).
///
/// Alur mengikuti pola kirim Lightning: isi alamat + nominal
/// (atau kirim semua) → biaya jaringan ditampilkan sebagai
/// PERKIRAAN → getar + dialog konfirmasi berisi alamat penuh →
/// kirim dengan tarif eksplisit yang sama dengan yang
/// ditampilkan. Sesudah siaran, status jujur: menunggu
/// konfirmasi jaringan terjadwal, bukan "selesai".
class OnchainSendScreen extends StatefulWidget {
  final LspService lspService;

  /// Saldo spendable saat layar dibuka (nusan utuh) — dari
  /// ringkasan layar Dompet On-chain, supaya angka "bisa
  /// dikirim" sama dengan yang baru dilihat user.
  final BigInt spendableSats;
  final FeeEstimateService? feeEstimateService;
  final OnchainHistoryStore? historyStore;

  const OnchainSendScreen({
    super.key,
    required this.lspService,
    required this.spendableSats,
    this.feeEstimateService,
    this.historyStore,
  });

  @override
  State<OnchainSendScreen> createState() => _OnchainSendScreenState();
}

class _OnchainSendScreenState extends State<OnchainSendScreen> {
  final _addressController = TextEditingController();
  final _amountController = TextEditingController();
  late final FeeEstimateService _feeEstimates;

  bool _sendAll = false;
  bool _sending = false;
  String? _error;
  String? _sentTxid;

  /// Tarif yang akan dipakai (nusan/vB). Null selama perkiraan
  /// diambil; sesudahnya selalu terisi — dari electrs, atau
  /// tarif minimum jaringan dengan label terbuka
  /// ([_feeIsFallback]).
  double? _feeRateSatPerVb;
  bool _feeIsFallback = false;

  @override
  void initState() {
    super.initState();
    _feeEstimates = widget.feeEstimateService ?? FeeEstimateService();
    _muatTarif();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Ambil tarif live electrs. Gagal = tarif minimum jaringan
  /// yang DITAMPILKAN sebagai cadangan terbuka — pengiriman
  /// tidak terkunci oleh estimator yang gagal (testnet), dan
  /// tidak ada biaya yang dikarang diam-diam.
  Future<void> _muatTarif() async {
    final rate = await _feeEstimates.fetchFeeRateSatPerVb();
    if (!mounted) return;
    setState(() {
      _feeRateSatPerVb = rate ?? fallbackFeeRateSatPerVb;
      _feeIsFallback = rate == null;
    });
  }

  BigInt get _estimatedFeeSats =>
      estimateSendFeeSats(_feeRateSatPerVb ?? fallbackFeeRateSatPerVb);

  String _amountText(BigInt sats) =>
      '${context.formatWalletAmountNumber(sats * BigInt.from(1000))} '
      '${context.displayUnit.label}';

  /// Nominal isian sebagai nusan utuh, atau null bila tidak
  /// terbaca / bukan kelipatan nusan utuh (pecahan msat tidak
  /// bisa dikirim on-chain).
  BigInt? get _enteredAmountSats {
    final msat = parseAmountInputToMsat(
      _amountController.text,
      UnitController.unit.value,
      locale: LocaleController.locale.value.languageCode,
    );
    if (msat == null) return null;
    if (msat % BigInt.from(1000) != BigInt.zero) return null;
    return msat ~/ BigInt.from(1000);
  }

  Future<void> _vibrateConfirm() async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(duration: 150);
      }
    } catch (_) {
      // Tanpa getar pun konfirmasi tetap jalan.
    }
  }

  /// Validasi isian; mengembalikan pesan error ramah atau null
  /// bila siap dikonfirmasi.
  String? _validate() {
    final l10n = context.l10n;
    final problem = validateOnchainAddress(
      _addressController.text,
      isTestnet: AppConfig.isTestnet,
    );
    switch (problem) {
      case OnchainAddressProblem.empty:
        return l10n.onchainSendAddressEmpty;
      case OnchainAddressProblem.invalid:
        return l10n.onchainSendAddressInvalid;
      case OnchainAddressProblem.wrongNetwork:
        return AppConfig.isTestnet
            ? l10n.onchainSendAddressWrongNetworkTestnet
            : l10n.onchainSendAddressWrongNetworkMainnet;
      case null:
        break;
    }
    if (_sendAll) {
      final received = estimateSendAllReceivedSats(
        spendableSats: widget.spendableSats,
        estimatedFeeSats: _estimatedFeeSats,
      );
      if (received < onchainDustLimitSats) {
        return l10n.onchainSendAmountTooBig;
      }
      return null;
    }
    final amount = _enteredAmountSats;
    if (amount == null) return l10n.onchainSendAmountInvalid;
    if (amount < onchainDustLimitSats) {
      return l10n.onchainSendAmountTooSmall;
    }
    if (!exactAmountFits(
      amountSats: amount,
      spendableSats: widget.spendableSats,
      estimatedFeeSats: _estimatedFeeSats,
    )) {
      return l10n.onchainSendAmountTooBig;
    }
    return null;
  }

  Future<void> _onSendPressed() async {
    final error = _validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _error = null);
    await _vibrateConfirm();
    if (!mounted) return;
    final l10n = context.l10n;
    final address = onchainAddressForConfirm(_addressController.text);
    final receivedEstimate = estimateSendAllReceivedSats(
      spendableSats: widget.spendableSats,
      estimatedFeeSats: _estimatedFeeSats,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.onchainSendConfirmTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.onchainSendConfirmBody),
              const SizedBox(height: 12),
              // Alamat penuh, tidak dipotong: ini yang harus
              // diperiksa huruf demi huruf.
              SelectableText(
                address,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 12),
              if (_sendAll) ...[
                Text(l10n.onchainSendConfirmAll),
                const SizedBox(height: 4),
                Text(
                  l10n.onchainSendReceivedEstimate(
                    _amountText(receivedEstimate),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ] else
                Text(
                  l10n.onchainSendConfirmAmount(
                    _amountText(_enteredAmountSats!),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              const SizedBox(height: 4),
              Text(l10n.onchainSendConfirmFee(_amountText(_estimatedFeeSats))),
              if (_feeIsFallback) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.onchainSendFeeFallback,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.palette.muted,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                l10n.onchainSendConfirmMining,
                style: TextStyle(fontSize: 12.5, color: context.palette.muted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.onchainSendConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _send(address);
  }

  Future<void> _send(String address) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final feeRate = feeRateSatPerKwu(
        _feeRateSatPerVb ?? fallbackFeeRateSatPerVb,
      );
      final txid = _sendAll
          ? await widget.lspService.sendAllOnchain(
              address: address,
              feeRateSatPerKwu: feeRate,
            )
          : await widget.lspService.sendOnchain(
              address: address,
              amountSats: _enteredAmountSats!,
              feeRateSatPerKwu: feeRate,
            );
      // Catat riwayat lokal di HP (list bawah Dompet On-chain).
      // Kegagalan mencatat tidak menggagalkan kiriman.
      try {
        final nodeId = await widget.lspService.ownNodeId();
        await (widget.historyStore ?? OnchainHistoryStore()).add(
          nodeId: nodeId,
          record: OnchainSendRecord(
            txid: txid,
            amountSats: _sendAll
                ? estimateSendAllReceivedSats(
                    spendableSats: widget.spendableSats,
                    estimatedFeeSats: _estimatedFeeSats,
                  )
                : _enteredAmountSats!,
            address: address,
            sentAtMs: DateTime.now().millisecondsSinceEpoch,
            sendAll: _sendAll,
          ),
        );
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sentTxid = txid;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = friendlyError(
          e,
          fallback: context.l10n.onchainSendFailed,
          l10n: context.l10n,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.onchainSendTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _sentTxid != null ? _buildSuccess(context) : _buildForm(context),
    );
  }

  Widget _buildSuccess(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 44,
            color: Color(0xFF34D399),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.onchainSendSuccessTitle,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onchainSendSuccessBody,
            style: TextStyle(color: context.palette.muted),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.onchainSendTxid,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.palette.label,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SelectableText(
                    _sentTxid!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: Color(0xFF34D399)),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _sentTxid!));
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l10n.txCopied)));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _sentTxid),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                l10n.onchainSendBack,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final l10n = context.l10n;
    final receivedEstimate = estimateSendAllReceivedSats(
      spendableSats: widget.spendableSats,
      estimatedFeeSats: _estimatedFeeSats,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.onchainSendSpendable(_amountText(widget.spendableSats)),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.palette.label,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.onchainSendAddressLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.palette.label,
            ),
          ),
          const SizedBox(height: 8),
          // Readonly (permintaan NUX 14 Des 2026): alamat hanya
          // masuk lewat Tempel / Pindai QR — mengetik manual
          // alamat panjang rawan salah huruf dan tidak bisa
          // dibatalkan sesudah terkirim.
          TextField(
            controller: _addressController,
            readOnly: true,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
            decoration: InputDecoration(
              hintText: l10n.onchainSendAddressHint,
              hintStyle: TextStyle(color: context.palette.hint),
              filled: true,
              fillColor: context.palette.cardAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              suffixIcon: _addressController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.onchainSendClearAddress,
                      icon: Icon(
                        Icons.clear_rounded,
                        color: context.palette.muted,
                      ),
                      onPressed: () {
                        setState(() {
                          _addressController.clear();
                          _error = null;
                        });
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    final text = data?.text?.trim();
                    if (text == null || text.isEmpty || !mounted) return;
                    setState(() {
                      _addressController.text = normalizeOnchainAddress(text);
                      _error = null;
                    });
                  },
                  icon: const Icon(
                    Icons.paste,
                    color: Color(0xFF34D399),
                    size: 18,
                  ),
                  label: Text(
                    l10n.paste,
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final scanned = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(builder: (_) => const ScanScreen()),
                    );
                    if (!mounted || scanned == null) return;
                    setState(() {
                      _addressController.text = normalizeOnchainAddress(
                        scanned,
                      );
                      _error = null;
                    });
                  },
                  icon: const Icon(
                    Icons.qr_code_scanner,
                    color: Color(0xFF34D399),
                    size: 18,
                  ),
                  label: Text(
                    l10n.scanQr,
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
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.onchainSendAmountLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.palette.label,
                  ),
                ),
              ),
              FilterChip(
                label: Text(l10n.onchainSendAll),
                selected: _sendAll,
                onSelected: (selected) {
                  setState(() {
                    _sendAll = selected;
                    _error = null;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            enabled: !_sendAll,
            inputFormatters: [
              AmountInputFormatter(
                thousandsSep: context.l10n.localeName == 'en' ? ',' : '.',
                decimalSep: context.l10n.localeName == 'en' ? '.' : ',',
              ),
            ],
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              hintText: '0',
              hintStyle: TextStyle(color: context.palette.hint),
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
                fontWeight: FontWeight.w600,
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 14),
          if (_feeRateSatPerVb == null)
            const LinearProgressIndicator(color: Color(0xFF34D399))
          else ...[
            Text(
              l10n.onchainSendFeeEstimate(_amountText(_estimatedFeeSats)),
              style: TextStyle(color: context.palette.muted),
            ),
            if (_feeIsFallback) ...[
              const SizedBox(height: 4),
              Text(
                l10n.onchainSendFeeFallback,
                style: TextStyle(fontSize: 12.5, color: context.palette.muted),
              ),
            ],
            if (_sendAll) ...[
              const SizedBox(height: 4),
              Text(
                l10n.onchainSendReceivedEstimate(_amountText(receivedEstimate)),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.palette.label,
                ),
              ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: TextStyle(color: context.palette.dangerSoft)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: (_sending || _feeRateSatPerVb == null)
                  ? null
                  : _onSendPressed,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _sending ? l10n.onchainSendSending : l10n.onchainSendButton,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
