import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../locale_controller.dart';
import '../theme.dart';
import '../services/store_settings.dart';
import '../utils/format.dart';
import 'store_customers_screen.dart';
import 'store_license_screen.dart';
import 'store_operators_screen.dart';
import 'store_point_rules_screen.dart';

/// Layar Pengaturan Toko Tokow v2: nama toko (kop struk)
/// dan parameter program poin nusan milik toko ini.
///
/// Semua angka adalah kebijakan toko sendiri (pedoman miniPOS):
/// kelipatan perolehan & poin per kelipatan menentukan poin yang
/// lahir dari belanja rupiah; nilai potongan per poin adalah
/// aturan diskon saat poin ditukar (BUKAN kurs); batas maksimum
/// membatasi diskon poin per transaksi. Menyimpan menulis ke
/// [StoreSettingsStore]; layar Tokow membaca ulang
/// pengaturan ini saat kembali dari layar ini.
///
/// Saklar (program poin, tampilkan nomor tag) dan daftar
/// metode bayar disimpan SEGERA saat diubah (temuan NUX
/// 30 Nov 2026: perubahan hilang bila layar ditinggal tanpa
/// menekan Simpan) — isian teks/angka tetap lewat tombol
/// Simpan. Penyimpanan segera membaca simpanan terakhir lalu
/// mengubah satu field saja, jadi coretan teks yang belum
/// disimpan tidak ikut tertulis.
///
/// Batas gratis (30 Nov 2026): pengaturan nota (nama toko =
/// kop struk + teks kaki struk) hanya untuk Tokow berbayar —
/// di versi gratis kedua field itu terkunci (pakai bawaan) dan
/// Simpan tidak mengubahnya. [isUnlocked] dibawa dari layar
/// Mode Toko (bawaan false = batasan gratis berlaku).
class StoreSettingsScreen extends StatefulWidget {
  StoreSettingsScreen({
    super.key,
    StoreSettingsStore? store,
    this.isUnlocked = false,
    this.nodeIdHex,
  }) : _store = store ?? StoreSettingsStore();

  final StoreSettingsStore _store;
  final bool isUnlocked;
  final String? nodeIdHex;

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
  StoreSettingsStore get _store => widget._store;
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stepController = TextEditingController();
  final _perStepController = TextEditingController();
  final _rateController = TextEditingController();
  final _maxPercentController = TextEditingController();
  final _footerController = TextEditingController();
  final _thresholdController = TextEditingController();
  final _taxRateController = TextEditingController();
  final _methodController = TextEditingController();
  final _tgTokenController = TextEditingController();
  final _tgChatController = TextEditingController();

  /// Master metode bayar non-tunai yang sedang disunting.
  List<String> _methods = const [];
  bool _pointsEnabled = true;
  bool _showToken = true;

  /// Status berbayar lokal — salinan [widget.isUnlocked] yang bisa
  /// berubah di layar ini sendiri (buka kunci dari Pengaturan
  /// langsung membuka field nota, tanpa menunggu kembali ke kasir).
  bool _unlocked = false;

  /// Pajak aktif sebagai bawaan tiap nota (fix ON/OFF —
  /// kasir tetap bisa mengubahnya per nota di halaman
  /// pembayaran). Disimpan segera seperti saklar lain.
  bool _taxEnabled = false;

  /// Pengaturan saat layar dibuka — dipakai Simpan saat nota
  /// terkunci (nama + kaki struk tidak boleh berubah di versi
  /// gratis, walau controller sempat terisi nilai lain).
  StoreSettings _loaded = StoreSettings.defaults;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _unlocked = widget.isUnlocked;
    // Pratinjau perolehan mengikuti ketikan kasir.
    _stepController.addListener(_refreshPreview);
    _perStepController.addListener(_refreshPreview);
    _load();
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stepController.dispose();
    _perStepController.dispose();
    _rateController.dispose();
    _maxPercentController.dispose();
    _footerController.dispose();
    _thresholdController.dispose();
    _taxRateController.dispose();
    _methodController.dispose();
    _tgTokenController.dispose();
    _tgChatController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final settings = await _store.load();
    if (!mounted) return;
    setState(() {
      _loaded = settings;
      _nameController.text = settings.storeName;
      _addressController.text = settings.storeAddress;
      _cityController.text = settings.storeCity;
      _pointsEnabled = settings.pointsEnabled;
      _stepController.text = settings.earnStepRp.toString();
      _perStepController.text = settings.earnPointsPerStep.toString();
      _rateController.text = settings.redeemRateRp.toString();
      _maxPercentController.text =
          settings.maxRedeemPercent?.toString() ?? '';
      _footerController.text = settings.receiptFooterText;
      _showToken = settings.showTokenNumber;
      _taxEnabled = settings.taxEnabled;
      _taxRateController.text = settings.taxRatePercent.toString();
      _thresholdController.text =
          settings.adminDiscountThresholdPercent.toString();
      _methods = List.of(settings.paymentMethods);
      _tgTokenController.text = settings.telegramBotToken;
      _tgChatController.text = settings.telegramChatId;
      _loading = false;
    });
  }

  /// Antre simpan-segera: saklar & metode bayar ditulis
  /// berurutan supaya dua ketukan cepat tidak saling
  /// menimpa (baca–ubah–tulis yang kedua melihat hasil
  /// yang pertama).
  Future<void> _persistChain = Future.value();

  /// Simpan SEGERA satu perubahan diskrit (saklar / metode
  /// bayar): baca simpanan terakhir, ubah hanya field yang
  /// disebut, tulis kembali. Coretan teks/angka di layar
  /// tidak ikut tertulis — itu jalurnya tombol Simpan.
  void _persistNow({
    bool? pointsEnabled,
    bool? showTokenNumber,
    bool? taxEnabled,
    List<String>? paymentMethods,
  }) {
    _persistChain = _persistChain.then((_) async {
      final current = await _store.load();
      await _store.save(
        current.copyWith(
          pointsEnabled: pointsEnabled,
          showTokenNumber: showTokenNumber,
          taxEnabled: taxEnabled,
          paymentMethods: paymentMethods,
        ),
      );
    });
  }

  int? _parseField(TextEditingController c) =>
      int.tryParse(c.text.replaceAll('.', '').replaceAll(',', '').trim());

  Future<void> _save() async {
    final l10n = context.l10n;
    final step = _parseField(_stepController);
    final perStep = _parseField(_perStepController);
    final rate = _parseField(_rateController);
    final maxRaw = _maxPercentController.text.trim();
    final maxPercent = maxRaw.isEmpty ? null : int.tryParse(maxRaw);
    final threshold = _parseField(_thresholdController);
    final taxRate = _parseField(_taxRateController);
    final invalid =
        step == null ||
        step <= 0 ||
        perStep == null ||
        perStep < 0 ||
        rate == null ||
        rate <= 0 ||
        threshold == null ||
        threshold < 0 ||
        threshold > 100 ||
        taxRate == null ||
        taxRate < 0 ||
        taxRate > 100 ||
        (maxRaw.isNotEmpty &&
            (maxPercent == null || maxPercent < 1 || maxPercent > 100));
    if (invalid) {
      setState(() => _error = l10n.storeSettingsInvalid);
      return;
    }
    final settings = StoreSettings(
      // Nota terkunci di versi gratis: nama + kaki struk ikut
      // nilai yang sudah tersimpan, bukan coretan di layar.
      storeName: _unlocked
          ? _nameController.text.trim()
          : _loaded.storeName,
      pointsEnabled: _pointsEnabled,
      earnStepRp: step,
      earnPointsPerStep: perStep,
      redeemRateRp: rate,
      maxRedeemPercent: maxPercent,
      storeAddress: _addressController.text.trim(),
      storeCity: _cityController.text.trim(),
      showTokenNumber: _showToken,
      receiptFooterText: _unlocked
          ? _footerController.text.trim()
          : _loaded.receiptFooterText,
      adminDiscountThresholdPercent: threshold,
      paymentMethods: normalizePaymentMethods(_methods),
      telegramBotToken: _tgTokenController.text.trim(),
      telegramChatId: _tgChatController.text.trim(),
      taxEnabled: _taxEnabled,
      taxRatePercent: taxRate,
    );
    await _store.save(settings);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.storeSettingsSaved)));
    Navigator.pop(context);
  }

  /// Buka kunci Tokow dari Pengaturan — langsung ke layar lisensi
  /// tanpa dialog alasan (konteksnya sudah jelas: pengguna mengetuk
  /// tombolnya sendiri). Sesudah aktif, field nota langsung terbuka.
  Future<void> _bukaKunci() async {
    final activated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StoreLicenseScreen(nodeIdHex: widget.nodeIdHex),
      ),
    );
    if (activated == true && mounted) {
      setState(() => _unlocked = true);
    }
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? suffix,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        filled: true,
        fillColor: context.palette.cardAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.storeSettingsTitle),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF34D399)),
            )
          : ListView(
              // Atas 18 (bukan 4): field pertama tidak tertutup
              // AppBar transparan — pelajaran yang sama seperti
              // halaman Penyelesaian Pembayaran (temuan NUX
              // 4 Nov 2026).
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              children: [
                // Buka kunci dari Pengaturan (1 Des 2026): versi
                // gratis boleh mencoba tanpa lisensi, tapi pengguna
                // yang mau berbayar tidak harus menunggu sampai
                // menyentuh batas dulu — tombol ini langsung ke
                // layar lisensi. Sesudah aktif, field nota di bawah
                // langsung terbuka di layar ini.
                if (!_unlocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _bukaKunci,
                        icon: const Icon(Icons.lock_open_rounded),
                        label: Text(l10n.storeLicenseUnlockNow),
                      ),
                    ),
                  ),
                TextField(
                  controller: _nameController,
                  // Nota terkunci di versi gratis (nama toko = kop
                  // struk): field nonaktif + alasan di bawahnya.
                  enabled: _unlocked,
                  decoration: InputDecoration(
                    labelText: l10n.storeSettingsStoreName,
                    helperText: _unlocked
                        ? null
                        : l10n.storeLicenseFreeReceipt,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: l10n.storeSettingsAddress,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _cityController,
                  decoration: InputDecoration(
                    labelText: l10n.storeSettingsCity,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.storeSettingsPointsEnabled,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Switch(
                      value: _pointsEnabled,
                      onChanged: (v) {
                        setState(() => _pointsEnabled = v);
                        _persistNow(pointsEnabled: v);
                      },
                    ),
                  ],
                ),
                Text(
                  l10n.storeSettingsPointsHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 16),
                _numberField(
                  controller: _stepController,
                  label: l10n.storeSettingsEarnStep,
                  suffix: 'Rp',
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _perStepController,
                  label: l10n.storeSettingsEarnPoints,
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _rateController,
                  label: l10n.storeSettingsRedeemRate,
                  suffix: 'Rp',
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _maxPercentController,
                  label: l10n.storeSettingsMaxRedeem,
                  hint: l10n.storeSettingsMaxRedeemHint,
                  suffix: '%',
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.storeSettingsEarnPreview(
                    formatRupiah(_parseField(_stepController) ?? 0),
                    _parseField(_perStepController) ?? 0,
                  ),
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 22),
                // Pajak penjualan (GRATIS untuk semua tier):
                // tarif + bawaan tetap aktif/mati per nota.
                // Kasir tetap bisa mengubahnya untuk satu nota
                // di halaman pembayaran.
                Text(
                  l10n.storeSettingsTaxTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.storeSettingsTaxEnabled,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Switch(
                      value: _taxEnabled,
                      onChanged: (v) {
                        setState(() => _taxEnabled = v);
                        _persistNow(taxEnabled: v);
                      },
                    ),
                  ],
                ),
                Text(
                  l10n.storeSettingsTaxHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _taxRateController,
                  label: l10n.storeSettingsTaxRate,
                  suffix: '%',
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _footerController,
                  // Kaki struk terkunci di versi gratis (lihat nama
                  // toko di atas): nonaktif + alasan di helperText.
                  enabled: _unlocked,
                  decoration: InputDecoration(
                    labelText: l10n.storeSettingsFooterText,
                    hintText: l10n.storeSettingsFooterTextHint,
                    // Instruksi "kosongkan…" pindah ke helperText
                    // yang membungkus — sebagai hint ia terpotong
                    // (44 karakter).
                    helperText: _unlocked
                        ? l10n.storeSettingsFooterTextHelper
                        : l10n.storeLicenseFreeReceipt,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.storeSettingsShowToken,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Switch(
                      value: _showToken,
                      onChanged: (v) {
                        setState(() => _showToken = v);
                        _persistNow(showTokenNumber: v);
                      },
                    ),
                  ],
                ),
                Text(
                  l10n.storeSettingsShowTokenHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 22),
                Text(
                  l10n.storeSettingsAdminSection,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                _numberField(
                  controller: _thresholdController,
                  label: l10n.storeSettingsDiscountThresholdLabel,
                  suffix: '%',
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.storeSettingsDiscountThresholdHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 22),
                // Master metode bayar non-tunai (permintaan
                // NUX 5 Nov 2026): tampil sebagai pilihan
                // dropdown di halaman pembayaran.
                Text(
                  l10n.storePayMethodsTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.storePayMethodsHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final method in _methods)
                      Chip(
                        label: Text(method),
                        onDeleted: () {
                          final next = List.of(_methods)..remove(method);
                          setState(() => _methods = next);
                          _persistNow(paymentMethods: next);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _methodController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: l10n.storePayMethodNameLabel,
                          filled: true,
                          fillColor: context.palette.cardAlt,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () {
                        final name = _methodController.text.trim();
                        if (name.isEmpty) return;
                        final next = normalizePaymentMethods([
                          ..._methods,
                          name,
                        ]);
                        _methodController.clear();
                        setState(() => _methods = next);
                        _persistNow(paymentMethods: next);
                      },
                      child: Text(l10n.storePayMethodAdd),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                // Kirim Laporan via Telegram (hanya admin —
                // layar ini bergerbang PIN): token bot dari
                // BotFather + id chat owner; laporan terkirim
                // saat shift ditutup.
                Text(
                  l10n.storeTelegramTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.storeTelegramHint,
                  style: TextStyle(fontSize: 12, color: context.palette.muted),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tgTokenController,
                  decoration: InputDecoration(
                    labelText: l10n.storeTelegramTokenLabel,
                    hintText: l10n.storeTelegramTokenHint,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _tgChatController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.storeTelegramChatLabel,
                    hintText: l10n.storeTelegramChatHint,
                    // Penjelasan "ID numerik…" pindah ke helperText
                    // yang membungkus — sebagai hint ia terpotong
                    // (40 karakter).
                    helperText: l10n.storeTelegramChatHelper,
                    filled: true,
                    fillColor: context.palette.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    l10n.storeSettingsSave,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StorePointRulesScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline_rounded, size: 19),
                  label: Text(l10n.storeRulesButton),
                ),
                // Kelola operator & log aktivitas (Fase A) —
                // layar ini sendiri sudah di balik gerbang PIN
                // admin dari layar Mode Toko.
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StoreOperatorsScreen(
                        isUnlocked: _unlocked,
                        nodeIdHex: widget.nodeIdHex,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.people_rounded, size: 19),
                  label: Text(l10n.storeOperatorsTitle),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StoreAuditScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.fact_check_rounded, size: 19),
                  label: Text(l10n.storeAuditTitle),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StoreCustomersScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.person_rounded, size: 19),
                  label: Text(l10n.storeCustomerTitle),
                ),
              ],
            ),
    );
  }
}
