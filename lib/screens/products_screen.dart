import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'product_form.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.store});

  final Store store;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String _query = '';

  List<Product> get _found {
    final q = _query.trim().toLowerCase();
    return [
      for (final p in widget.store.products)
        if (p.name.toLowerCase().contains(q) || p.barcode.contains(q)) p,
    ];
  }

  void _add(Product product) {
    final added = widget.store.changeQty(product, 1);
    toast(context, added ? '${S.added}: ${product.name}' : S.noStock);
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return ScreenBody(
      title: S.products,
      action: IconButton.filledTonal(
        tooltip: S.newProduct,
        onPressed: () => showProductForm(context, widget.store),
        icon: const Icon(Icons.add),
      ),
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: S.search,
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        if (found.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text(S.nothingFound, style: hintStyle)),
          ),
        for (final product in found)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _tile(product),
          ),
      ],
    );
  }

  Widget _tile(Product p) {
    final low = p.stock <= 3;
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: itemStyle),
                const SizedBox(height: 6),
                Text(
                  money(p.price),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  p.stock == 0 ? S.outOfStock : 'На складе: ${p.stock} шт',
                  style: hintStyle.copyWith(color: low ? C.amber : C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton.filledTonal(
            tooltip: S.toCart,
            onPressed: p.stock == 0 ? null : () => _add(p),
            icon: const Icon(Icons.add_shopping_cart),
          ),
        ],
      ),
    );
  }
}
