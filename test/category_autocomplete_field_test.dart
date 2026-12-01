import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nux_wallet/theme.dart';
import 'package:nux_wallet/widgets/category_autocomplete_field.dart';

const _saved = ['Alat Tulis', 'Makanan', 'Minuman'];

Future<void> _pump(
  WidgetTester tester,
  TextEditingController controller,
) async {
  tester.view.physicalSize = const Size(800, 9000);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: CategoryAutocompleteField(
          controller: controller,
          savedCategories: _saved,
          labelText: 'Kategori',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ketik "min" -> saran Minuman; ketuk -> terisi',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(tester, controller);

    await tester.enterText(find.byType(TextField), 'min');
    await tester.pump();

    // Saran tampil sebagai ListTile di overlay (find.text juga
    // menangkap isi EditableText kolomnya sendiri).
    expect(find.widgetWithText(ListTile, 'Minuman'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Makanan'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Alat Tulis'), findsNothing);

    await tester.tap(find.widgetWithText(ListTile, 'Minuman'));
    await tester.pump();

    expect(controller.text, 'Minuman');
    // Daftar saran menutup sesudah dipilih.
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('ketik bebas kategori baru tetap boleh',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(tester, controller);

    await tester.enterText(find.byType(TextField), 'Camilan');
    await tester.pump();

    expect(find.byType(ListTile), findsNothing);
    expect(controller.text, 'Camilan');
  });

  testWidgets('kolom kosong yang difokuskan menampilkan semua tersimpan',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await _pump(tester, controller);

    await tester.tap(find.byType(TextField));
    await tester.pump();

    for (final name in _saved) {
      expect(find.widgetWithText(ListTile, name), findsOneWidget);
    }
  });
}
