import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

Future<void> showProductForm(
  BuildContext context,
  Store store, {
  String barcode = '',
}) {
  return showAppSheet<void>(
    context,
    S.newProduct,
    _ProductForm(store: store, barcode: barcode),
  );
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({required this.store, required this.barcode});

  final Store store;
  final String barcode;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _name = TextEditingController();
  late final _barcode = TextEditingController(text: widget.barcode);
  final _price = TextEditingController();
  final _stock = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _barcode, _price, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final price = int.tryParse(_price.text.trim());
    final stock = int.tryParse(_stock.text.trim());
    if (_name.text.trim().isEmpty ||
        _barcode.text.trim().isEmpty ||
        price == null ||
        price <= 0 ||
        stock == null ||
        stock < 0) {
      setState(() => _error = S.fillAll);
      return;
    }
    try {
      await widget.store.addProduct(
        _name.text,
        _barcode.text,
        price * 100,
        stock,
      );
      if (mounted) Navigator.pop(context);
    } on DatabaseException catch (e) {
      if (!e.isUniqueConstraintError()) rethrow;
      setState(() => _error = S.barcodeTaken);
    }
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: c,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(_name, S.name),
        _field(_barcode, S.barcode, number: true),
        _field(_price, S.price, number: true),
        _field(_stock, S.stock, number: true),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(_error!, style: const TextStyle(color: C.red)),
          ),
        FilledButton(onPressed: _save, child: const Text(S.save)),
      ],
    );
  }
}
