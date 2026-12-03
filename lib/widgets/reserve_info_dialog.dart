import 'package:flutter/material.dart';

import '../locale_controller.dart';
import '../theme.dart';

/// Dialog penjelasan cadangan pengaman channel — dipakai baris
/// "Dicadangkan" layar Kirim dan kartu channel Kelola Channel.
///
/// Penjelasan sengaja tidak ditaruh di layar (satu baris ringkas
/// + ikon info), supaya kartu tetap rapi: alasan cadangan hanya
/// muncul bila diketuk.
Future<void> showReserveInfoDialog(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: ctx.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: ctx.palette.border),
      ),
      title: Text(
        l10n.reserveInfoTitle,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: Text(
        l10n.reserveInfoBody,
        style: TextStyle(fontSize: 13.5, color: ctx.palette.label),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(
            l10n.reserveInfoClose,
            style: const TextStyle(
              color: Color(0xFF34D399),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
