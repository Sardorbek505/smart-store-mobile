import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Ввод количества числом: 20 дисков не набирать по одному.
Future<void> showQtyDialog(BuildContext context, Store store, Product p) {
  return showDialog<void>(
    context: context,
    builder: (_) => _QtyDialog(store: store, product: p),
  );
}

class _QtyDialog extends StatefulWidget {
  const _QtyDialog({required this.store, required this.product});

  final Store store;
  final Product product;

  @override
  State<_QtyDialog> createState() => _QtyDialogState();
}

class _QtyDialogState extends State<_QtyDialog> {
  late final _qty = TextEditingController(
    text: '${widget.store.qtyInCart(widget.product.id)}',
  );
  String? _error;

  @override
  void initState() {
    super.initState();
    // Старое число выделено: новое набирается поверх.
    _qty.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _qty.text.length,
    );
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  void _save() {
    final value = int.tryParse(_qty.text) ?? 0;
    if (widget.store.setQty(widget.product, value)) {
      Navigator.pop(context);
    } else {
      setState(() => _error = S.inStock(widget.product.stock));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text(S.qtyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.product.name, style: hintStyle),
          const SizedBox(height: 10),
          NumberField(_qty, S.qtyLabel, maxLength: 6, autofocus: true),
          const SizedBox(height: 8),
          ErrorText(_error),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(S.cancel),
        ),
        TextButton(onPressed: _save, child: const Text(S.done)),
      ],
    );
  }
}
