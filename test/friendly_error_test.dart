import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/utils/friendly_error.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('id'));

  test('gerbang kirim belum terhubung tampil jujur, bukan fallback umum',
      () {
    final msg = friendlyError(
      StateError(
          'LSP belum terhubung. Periksa koneksi internet Anda, '
          'lalu coba lagi.'),
      fallback: l10n.payFailed,
      l10n: l10n,
    );
    expect(msg, l10n.errorConnection);
    expect(msg, isNot(l10n.payFailed));
  });
}
