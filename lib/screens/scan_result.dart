import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'product_form.dart';
import '../icons.dart';

/// Что нашлось по коду.
class ScanResult extends StatelessWidget {
  const ScanResult({
    super.key,
    required this.store,
    required this.code,
    required this.canUndo,
    required this.onUndo,
    required this.onMore,
  });

  final Store store;
  final String code;
  final bool canUndo;
  final VoidCallback onUndo;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final product = store.findByBarcode(code);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: product == null ? _unknown(context) : _known(product),
      ),
    );
  }

  List<Widget> _unknown(BuildContext context) => [
    const Text(S.notFound, style: itemStyle),
    const SizedBox(height: 4),
    Text(code, style: hintStyle),
    const SizedBox(height: 12),
    FilledButton(
      onPressed: () => showProductForm(context, store, barcode: code),
      child: const Text(S.addIt),
    ),
  ];

  List<Widget> _known(Product product) {
    final inCart = store.qtyInCart(product.id);
    final full = inCart >= product.stock;
    return [
      Text(product.name, style: itemStyle),
      const SizedBox(height: 6),
      Text(money(product.price), style: priceStyle),
      const SizedBox(height: 4),
      Text(
        product.stock == 0
            ? S.outOfStock
            : '${S.inCart(inCart)} · ${S.inStock(product.stock)}',
        style: hintStyle.copyWith(color: full ? C.amber : C.muted),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: FilledButton.tonal(
              onPressed: canUndo ? onUndo : null,
              child: const Text(S.undo),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: full ? null : onMore,
              child: const Text(S.oneMore),
            ),
          ),
        ],
      ),
    ];
  }
}

/// Полоса внизу сканера: сколько уже набрано и переход к оплате.
class CartStrip extends StatelessWidget {
  const CartStrip({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    if (store.cartCount == 0) return const SizedBox.shrink();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(AppIcons.sale),
          label: Text(S.goToSale(money(store.cartTotal))),
        ),
      ),
    );
  }
}
