import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Без [product] создаёт новый товар, с ним меняет цену и принимает приход.
Future<void> showProductForm(
  BuildContext context,
  Store store, {
  Product? product,
  String barcode = '',
}) {
  return showAppSheet<void>(
    context,
    product == null ? S.newProduct : S.editProduct,
    product == null
        ? _NewProductForm(store: store, barcode: barcode)
        : _EditProductForm(store: store, product: product),
  );
}

class _NewProductForm extends StatefulWidget {
  const _NewProductForm({required this.store, required this.barcode});

  final Store store;
  final String barcode;

  @override
  State<_NewProductForm> createState() => _NewProductFormState();
}

class _NewProductFormState extends State<_NewProductForm> {
  final _name = TextEditingController();
  late final _barcode = TextEditingController(text: widget.barcode);
  final _price = TextEditingController();
  final _stock = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _barcode, _price, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final price = int.tryParse(_price.text);
    final stock = int.tryParse(_stock.text);
    if (_name.text.trim().isEmpty ||
        _barcode.text.trim().isEmpty ||
        price == null ||
        stock == null) {
      setState(() => _error = S.fillAll);
      return;
    }
    if (price == 0) {
      setState(() => _error = S.badPrice);
      return;
    }
    _saving = true;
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
      if (mounted) setState(() => _error = S.barcodeTaken);
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 10);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: S.name),
        ),
        gap,
        NumberField(_barcode, S.barcode, maxLength: 14),
        gap,
        NumberField(_price, S.price),
        gap,
        NumberField(_stock, S.stock, maxLength: 6),
        gap,
        ErrorText(_error),
        FilledButton(onPressed: _save, child: const Text(S.save)),
      ],
    );
  }
}

class _EditProductForm extends StatefulWidget {
  const _EditProductForm({required this.store, required this.product});

  final Store store;
  final Product product;

  @override
  State<_EditProductForm> createState() => _EditProductFormState();
}

class _EditProductFormState extends State<_EditProductForm> {
  late final _price = TextEditingController(
    text: '${widget.product.price ~/ 100}',
  );
  final _received = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    _received.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final price = int.tryParse(_price.text);
    if (price == null || price == 0) {
      setState(() => _error = S.badPrice);
      return;
    }
    _saving = true;
    await widget.store.updateProduct(
      widget.product.id,
      price: price * 100,
      received: int.tryParse(_received.text) ?? 0,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 10);
    final p = widget.product;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(p.name, style: itemStyle),
        const SizedBox(height: 4),
        Text('${p.barcode} · ${S.inStock(p.stock)}', style: hintStyle),
        const SizedBox(height: 14),
        NumberField(_price, S.price),
        gap,
        NumberField(_received, S.received, maxLength: 6),
        gap,
        ErrorText(_error),
        FilledButton(onPressed: _save, child: const Text(S.save)),
      ],
    );
  }
}
