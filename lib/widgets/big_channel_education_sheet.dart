import 'package:flutter/material.dart';

import '../locale_controller.dart';
import '../theme.dart';
import '../unit_controller.dart';

/// Lembar edukasi channel besar pertama (lapis pencegahan
/// rancangan pemulihan channel §6): tampil sekali saja di
/// Beranda saat total saldo channel pertama kali mencapai
/// ambang 100 NUX. Isinya satu hal penting dalam bahasa
/// orang biasa — frasa melindungi saldo on-chain, saldo
/// channel hanya aman selama aplikasi tidak dihapus, pindah
/// HP lewat tombol aman, dan bila terlanjur ada pemulihan
/// lewat Admin KMKS (tanpa pernah mengirim frasa ke siapa
/// pun).
///
/// Lembar ini tidak memblokir alur pembayaran: ia hanya
/// muncul di Beranda, bisa ditutup, dan tidak mengulang
/// (bendera persisten di ChannelSafetyStore, ditandai
/// pemanggil saat lembar ditampilkan).
class BigChannelEducationSheet extends StatelessWidget {
  /// Total saldo channel saat lembar tampil (msat), disebut
  /// persis di badan teks supaya edukasinya konkret.
  final BigInt balanceMsat;

  /// Buka alur Pindah HP dengan Aman (lembar ditutup dulu
  /// oleh pemanggil).
  final VoidCallback onMovePhone;

  const BigChannelEducationSheet({
    super.key,
    required this.balanceMsat,
    required this.onMovePhone,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        const Color(0xFFF59E0B).withValues(alpha: 0.25),
                        const Color(0xFFF59E0B).withValues(alpha: 0.08),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    color: Color(0xFFF59E0B),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    context.l10n.bigChannelTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              context.l10n.bigChannelBody(
                context.formatWalletAmount(balanceMsat),
              ),
              style: TextStyle(
                fontSize: 13.5,
                color: context.palette.secondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onMovePhone,
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(
                context.l10n.movePhoneTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: context.palette.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                context.l10n.bigChannelUnderstand,
                style: TextStyle(color: context.palette.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
