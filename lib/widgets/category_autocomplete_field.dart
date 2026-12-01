import 'package:flutter/material.dart';

import '../services/store_catalog.dart';
import '../theme.dart';

/// Isian Kategori dengan autocomplete dari kategori yang sudah
/// tersimpan — dipakai dialog Tambah/Ubah Produk Tokow.
///
/// Ketik bebas tetap boleh (kategori baru); saran dari yang
/// sudah ada menjaga ejaan seragam antar produk (kategori =
/// kunci pengelompokan laporan). RawAutocomplete dipakai supaya
/// controller-nya tetap milik pemanggil (yang dibaca saat
/// simpan), bukan controller internal Autocomplete.
class CategoryAutocompleteField extends StatefulWidget {
  const CategoryAutocompleteField({
    super.key,
    required this.controller,
    required this.savedCategories,
    required this.labelText,
  });

  /// Controller isian — dibaca pemanggil saat simpan.
  final TextEditingController controller;

  /// Nama kategori tersimpan (mis. dari catalogCategories).
  final List<String> savedCategories;

  final String labelText;

  @override
  State<CategoryAutocompleteField> createState() =>
      _CategoryAutocompleteFieldState();
}

class _CategoryAutocompleteFieldState
    extends State<CategoryAutocompleteField> {
  // RawAutocomplete menuntut focusNode dan textEditingController
  // sama-sama diisi atau sama-sama kosong — focusNode milik
  // widget ini, controller milik pemanggil.
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      optionsBuilder: (value) =>
          suggestCategoryNames(widget.savedCategories, value.text),
      onSelected: (option) => widget.controller.text = option,
      fieldViewBuilder: (context, textCtl, focusNode, onFieldSubmitted) {
        return TextField(
          controller: textCtl,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: widget.labelText,
            filled: true,
            fillColor: context.palette.cardAlt,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            color: context.palette.card,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: options.length,
                itemBuilder: (context, i) {
                  final option = options.elementAt(i);
                  return ListTile(
                    dense: true,
                    title: Text(option),
                    onTap: () => onSelected(option),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
