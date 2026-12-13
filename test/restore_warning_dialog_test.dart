import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/restore_screen.dart';
import 'package:nux_wallet/theme.dart';

// Frasa uji BIP39 yang sah (vektor uji standar, BUKAN frasa
// dompet siapa pun): 11x "abandon" + "about".
const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';

const _genericBody =
    'Dompet yang sedang aktif akan DIHAPUS PERMANEN beserta seluruh datanya. '
    'Memulihkan frasa apa pun — termasuk frasa dompet lain — menghapus '
    'dompet ini beserta channel-nya. Lanjutkan HANYA bila dompet aktif '
    'masih kosong, atau frasanya sudah '
    'dicadangkan. Frasa hanya memulihkan dompet — status channel Lightning '
    'tidak ikut pulih.';

/// Buka layar Restore, tempel frasa uji, tekan Pulihkan Dompet
/// sampai dialog konfirmasi tampil. [loader] adalah pembaca
/// saldo channel dompet aktif yang diuji.
Future<void> _openDialog(
  WidgetTester tester, {
  required Future<BigInt?> Function()? loader,
  required void Function(String) onRestore,
}) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  const platform = MethodChannel('flutter/platform', JSONMethodCodec());
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(platform, (
    MethodCall call,
  ) async {
    if (call.method == 'Clipboard.getData') {
      return {'text': _phrase};
    }
    return null;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      platform,
      null,
    ),
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RestoreScreen(
        onRestore: (mnemonic) async => onRestore(mnemonic),
        channelBalanceLoader: loader,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.paste));
  await tester.pump();
  await tester.tap(find.text('Pulihkan Dompet'));
  await tester.pumpAndSettle();
}

TextButton _confirmButton(WidgetTester tester) => tester.widget<TextButton>(
  find.widgetWithText(TextButton, 'Hapus & Pulihkan'),
);

void main() {
  testWidgets('saldo channel di atas nol: angka persis + centang wajib', (
    tester,
  ) async {
    String? restored;
    await _openDialog(
      tester,
      // 1.750 NUX dalam msat; satuan tampilan bawaan nusan.
      loader: () async => BigInt.from(1750) * BigInt.from(100000000000),
      onRestore: (m) => restored = m,
    );

    expect(
      find.text(
        'Dompet yang sedang aktif akan DIHAPUS PERMANEN beserta seluruh '
        'datanya. Memulihkan frasa apa pun — termasuk frasa dompet lain — '
        'menghapus dompet ini beserta channel-nya. Saldo channel kamu saat '
        'ini 175.000.000.000 nusan. '
        'Frasa TIDAK mengembalikannya dari dompet ini — channel dan '
        'saldonya tidak ikut pulih.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Saya paham saldo channel sebesar 175.000.000.000 nusan '
        'tidak kembali dari frasa',
      ),
      findsOneWidget,
    );
    // Tombol hapus mati sebelum centang pernyataan paham.
    expect(_confirmButton(tester).onPressed, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(_confirmButton(tester).onPressed, isNotNull);

    await tester.tap(find.text('Hapus & Pulihkan'));
    await tester.pumpAndSettle();
    expect(restored, _phrase);
  });

  testWidgets('saldo channel nol terbaca: dialog ringan tanpa centang', (
    tester,
  ) async {
    await _openDialog(
      tester,
      loader: () async => BigInt.zero,
      onRestore: (_) {},
    );

    expect(find.text(_genericBody), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    expect(_confirmButton(tester).onPressed, isNotNull);
  });

  testWidgets('saldo tidak terbaca: peringatan generik + centang wajib, '
      'bukan nol palsu', (tester) async {
    await _openDialog(tester, loader: () async => null, onRestore: (_) {});

    expect(find.text(_genericBody), findsOneWidget);
    expect(
      find.text(
        'Saya paham saldo channel di dompet ini tidak kembali dari frasa',
      ),
      findsOneWidget,
    );
    expect(_confirmButton(tester).onPressed, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(_confirmButton(tester).onPressed, isNotNull);
  });

  testWidgets('pembaca saldo melempar: diperlakukan berisiko', (tester) async {
    await _openDialog(
      tester,
      loader: () async => throw StateError('node belum jalan'),
      onRestore: (_) {},
    );

    expect(find.text(_genericBody), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(_confirmButton(tester).onPressed, isNull);
  });
}
