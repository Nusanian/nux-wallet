import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../locale_controller.dart';
import '../services/store_license.dart';
import '../theme.dart';

/// Layar paywall Tokow (sekali bayar, rancangan-lisensi-mode-toko.md §4):
/// dibuka dari semua pintu masuk Tokow bila lisensi belum ada.
/// Menampilkan ID dompet (node id) + tombol salin — merchant butuh
/// menyalinnya untuk beli — kolom tempel kode + tombol Aktifkan,
/// dan cara beli lewat jalur OTA. Mengembalikan `true` (pop) bila
/// lisensi berhasil diaktifkan, supaya pemanggil langsung membuka
/// Tokow; `false`/null bila ditutup tanpa aktivasi.
///
/// Layar ini yang PERTAMA menampilkan node id dompet sendiri di
/// aplikasi (keputusan 26 Nov: Profile belum menampilkannya).
class StoreLicenseScreen extends StatefulWidget {
  const StoreLicenseScreen({
    super.key,
    required this.nodeIdHex,
    this.licenseService,
  });

  /// Node id dompet (66 hex). Null = dompet belum berjalan —
  /// aktivasi tidak bisa jalan tanpa node id untuk diverifikasi.
  final String? nodeIdHex;

  /// Bisa disuntik di tes (public key lab).
  final StoreLicenseService? licenseService;

  @override
  State<StoreLicenseScreen> createState() => _StoreLicenseScreenState();
}

class _StoreLicenseScreenState extends State<StoreLicenseScreen> {
  final _codeController = TextEditingController();
  LicenseCheck? _result;
  bool _busy = false;
  bool _activated = false;

  StoreLicenseService get _service =>
      widget.licenseService ?? StoreLicenseService();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final nodeId = widget.nodeIdHex;
    if (nodeId == null || _busy) return;
    setState(() {
      _busy = true;
      _result = null;
    });
    final check = await _service.verifyCode(
      _codeController.text,
      nodeId,
    );
    if (!mounted) return;
    if (check == LicenseCheck.valid) {
      await _service.saveCode(_codeController.text);
    }
    setState(() {
      _busy = false;
      _result = check;
      _activated = check == LicenseCheck.valid;
    });
  }

  void _copyNodeId() {
    final nodeId = widget.nodeIdHex;
    if (nodeId == null) return;
    Clipboard.setData(ClipboardData(text: nodeId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.storeLicenseNodeCopied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nodeId = widget.nodeIdHex;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.storeLicenseTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
        children: [
          Text(
            l10n.storeLicensePrice,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.storeLicensePackageTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          _bullet(l10n.storeLicensePackage1),
          _bullet(l10n.storeLicensePackage2),
          _bullet(l10n.storeLicensePackage3),
          const SizedBox(height: 22),
          Text(
            l10n.storeLicenseNodeTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          if (nodeId != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.cardAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SelectableText(
                      nodeId,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: _copyNodeId,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(l10n.storeLicenseNodeCopy),
                  ),
                ],
              ),
            )
          else
            Text(
              l10n.storeLicenseNodeMissing,
              style: TextStyle(fontSize: 13, color: context.palette.muted),
            ),
          const SizedBox(height: 22),
          TextField(
            controller: _codeController,
            enabled: nodeId != null && !_activated,
            decoration: InputDecoration(
              labelText: l10n.storeLicenseCodeLabel,
              hintText: l10n.storeLicenseCodeHint,
              filled: true,
              fillColor: context.palette.cardAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_result != null) _resultText(l10n, _result!),
          if (_activated) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.storeLicenseOpenStore),
            ),
          ] else
            ElevatedButton(
              onPressed:
                  nodeId == null || _busy ? null : _activate,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.storeLicenseActivate),
            ),
          const SizedBox(height: 22),
          Text(
            l10n.storeLicenseHowTitle,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.storeLicenseHowBody,
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.storeLicensePlaySoon,
            style: TextStyle(fontSize: 12, color: context.palette.muted),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ', style: TextStyle(fontSize: 13)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _resultText(AppLocalizations l10n, LicenseCheck result) {
    final (text, color) = switch (result) {
      LicenseCheck.valid => (
        l10n.storeLicenseValid,
        Colors.green,
      ),
      LicenseCheck.formatSalah => (
        l10n.storeLicenseFormatError,
        Colors.redAccent,
      ),
      LicenseCheck.tidakCocok => (
        l10n.storeLicenseMismatch,
        Colors.redAccent,
      ),
      LicenseCheck.kunciBelumAda => (
        l10n.storeLicenseNoKey,
        Colors.orange,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(text, style: TextStyle(fontSize: 13, color: color)),
    );
  }
}

/// Minta buka kunci dari layar mana pun di Tokow: tampilkan alasan
/// kenapa fitur ini terkunci, lalu buka layar lisensi. Kembalikan
/// true bila merchant berhasil mengaktifkan lisensi — pemanggil lalu
/// menyegarkan status terbukanya sendiri dan melanjutkan aksinya.
Future<bool> requestStoreUnlock(
  BuildContext context, {
  required String? nodeIdHex,
  required String reason,
}) async {
  final l10n = context.l10n;
  final open = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.palette.card,
      title: Text(l10n.storeLicenseUnlockNow),
      content: Text(reason),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.storeLicenseUnlockNow),
        ),
      ],
    ),
  );
  if (open != true || !context.mounted) return false;
  final activated = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => StoreLicenseScreen(nodeIdHex: nodeIdHex),
    ),
  );
  return activated == true;
}
