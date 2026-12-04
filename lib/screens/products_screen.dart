import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/leaving.dart';
import '../widgets/motion.dart';
import '../widgets/pull_search.dart';
import '../widgets/qty_stepper.dart';
import 'product_form.dart';
import 'qty_dialog.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.store, required this.onAdded});

  final Store store;

  /// Товар впервые положили в корзину этой кнопкой.
  final void Function(BuildContext button, String name) onAdded;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  int? _leaving; // товар, который сейчас уезжает из списка
  StockFilter _filter = StockFilter.all;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() => _query = '');
  }

  List<Product> get _found {
    final q = _query.trim().toLowerCase();
    return [
      for (final p in widget.store.products)
        if (_filter.matches(p.stock) &&
            (p.name.toLowerCase().contains(q) || p.barcode.contains(q)))
          p,
    ];
  }

  void _change(BuildContext button, Product product, int delta) {
    final first = widget.store.qtyInCart(product.id) == 0 && delta > 0;
    if (!widget.store.changeQty(product, delta)) {
      toast(context, S.noStock);
    } else if (first) {
      widget.onAdded(button, product.name);
    }
  }

  Future<void> _edit(Product p) async {
    final delete = await showProductForm(context, widget.store, product: p);
    if (delete != true || !mounted) return;
    setState(() => _leaving = p.id);
    await Future<void>.delayed(motionOf(context, leaveTime));
    await widget.store.deleteProduct(p.id);
    if (!mounted) return;
    setState(() => _leaving = null);
    toast(context, S.productDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return PullToSearch(
      onSearch: _searchFocus.requestFocus,
      child: ScreenBody(
        title: S.products,
        action: IconButton.filledTonal(
          tooltip: S.newProduct,
          onPressed: () => showProductForm(context, widget.store),
          icon: const Icon(Icons.add),
        ),
        children: [
          TextField(
            controller: _search,
            focusNode: _searchFocus,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: S.search,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: S.clear,
                      icon: const Icon(Icons.close),
                      onPressed: _clear,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          _filters(),
          const SizedBox(height: 8),
          if (found.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text(S.nothingFound, style: hintStyle)),
            ),
          for (final product in found)
            Leaving(
              key: ValueKey(product.id),
              leaving: _leaving == product.id,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _tile(product),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filters() {
    const labels = {
      StockFilter.all: S.filterAll,
      StockFilter.low: S.filterLow,
      StockFilter.out: S.filterOut,
    };
    return Wrap(
      spacing: 8,
      children: [
        for (final MapEntry(key: filter, value: label) in labels.entries)
          ChoiceChip(
            label: Text(label),
            selected: _filter == filter,
            showCheckmark: false,
            shape: const StadiumBorder(),
            side: BorderSide.none,
            backgroundColor: C.card,
            selectedColor: C.blue,
            labelStyle: TextStyle(
              fontFamily: fontName,
              fontWeight: FontWeight.w600,
              color: _filter == filter ? Colors.white : C.ink,
            ),
            onSelected: (_) => setState(() => _filter = filter),
          ),
      ],
    );
  }

  Widget _tile(Product p) {
    final low = p.stock <= lowStockLimit;
    return AppCard(
      onTap: () => _edit(p),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: itemStyle),
                const SizedBox(height: 6),
                Text(money(p.price), style: priceStyle),
                const SizedBox(height: 4),
                Text(
                  p.stock == 0 ? S.outOfStock : S.inStock(p.stock),
                  style: hintStyle.copyWith(color: low ? C.amber : C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Builder(
            builder: (button) => CartControl(
              qty: widget.store.qtyInCart(p.id),
              enabled: p.stock > 0,
              onChange: (delta) => _change(button, p, delta),
              onType: () => showQtyDialog(context, widget.store, p),
            ),
          ),
        ],
      ),
    );
  }
}
