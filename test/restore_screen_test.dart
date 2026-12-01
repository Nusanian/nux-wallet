import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/l10n/app_localizations.dart';
import 'package:nux_wallet/screens/restore_screen.dart';
import 'package:nux_wallet/theme.dart';

// Frasa uji BIP39 yang sah (vektor uji standar, BUKAN frasa dompet
// siapa pun): 11x "abandon" + "about".
const _phrase =
    'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';

Widget _app(Widget home) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

Future<void> _openRestore(WidgetTester tester) async {
  // Lebar logis 400 (fisik 1200 @ DPR 3): viewport 800 fisik
  // (= 267 logis) terlalu sempit untuk baris jumlah-kata +
  // tombol Tempel — overflow 12px yang tidak terjadi di HP
  // nyata (lebar logis >= 320).
  tester.view.physicalSize = const Size(1200, 9000);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    _app(RestoreScreen(onRestore: (_) async {})),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kolom frasa hanya-baca, hint-nya tempel',
      (tester) async {
    await _openRestore(tester);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.readOnly, isTrue);
    expect(
      find.text('Tempel frasa, pisahkan tiap kata dengan spasi'),
      findsOneWidget,
    );
    // Tombol Tempel tetap ada — itu satu-satunya jalan frasa masuk.
    expect(find.byIcon(Icons.paste), findsOneWidget);
  });

  testWidgets('tombol Tempel mengisi kolom dari clipboard',
      (tester) async {
    await _openRestore(tester);

    // Clipboard diuji lewat mock saluran platform yang menyimpan
    // data setData dan mengembalikannya di getData (mock bawaan
    // flutter_test tidak menjawab setData — tes menggantung).
    String? clipboardText;
    // Saluran platform sistem memakai JSONMethodCodec (bukan
    // StandardMethodCodec bawaan MethodChannel) — mock dengan
    // codec yang salah membuat decode panggilan gagal
    // ("Message corrupted").
    const platform = MethodChannel(
      'flutter/platform',
      JSONMethodCodec(),
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      platform,
      (MethodCall call) async {
        switch (call.method) {
          case 'Clipboard.setData':
            clipboardText =
                (call.arguments as Map?)?['text'] as String?;
            return null;
          case 'Clipboard.getData':
            return clipboardText == null
                ? null
                : {'text': clipboardText};
          default:
            return null;
        }
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(platform, null));

    await Clipboard.setData(const ClipboardData(text: _phrase));

    await tester.tap(find.byIcon(Icons.paste));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      _phrase,
    );
    expect(find.text('12 kata'), findsOneWidget);
  });
}
