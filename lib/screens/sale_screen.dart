import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/slide_to_pay.dart';
import 'sale_sheets.dart';

class SaleScreen extends StatefulWidget {
  const SaleScreen({super.key, required this.store});

  final Store store;

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  bool _onDebt = false;
  Debtor? _customer;

  Future<void> _pay() async {
    var customer = _customer;
    if (_onDebt && customer == null) {
      customer = await pickCustomer(context, widget.store);
      if (customer == null) return;
    }
    try {
      await widget.store.checkout(debtorId: _onDebt ? customer!.id : null);
    } on StateError catch (e) {
      if (mounted) toast(context, e.message);
      return;
    }
    if (!mounted) return;
    toast(context, _onDebt ? S.debtDone : S.saleDone);
    setState(() {
      _customer = null;
      _onDebt = false;
    });
  }

  Future<void> _chooseCustomer() async {
    final picked = await pickCustomer(context, widget.store);
    if (picked != null) setState(() => _customer = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final lines = store.cart;
    if (lines.isEmpty) {
      return const ScreenBody(
        title: S.sale,
        children: [
          SizedBox(height: 120),
          Icon(Icons.shopping_bag_outlined, size: 48, color: C.muted),
          SizedBox(height: 12),
          Center(child: Text(S.emptyCart, style: itemStyle)),
          SizedBox(height: 4),
          Center(child: Text(S.emptyCartHint, style: hintStyle)),
        ],
      );
    }
    return ScreenBody(
      title: S.sale,
      children: [
        const Center(child: Text(S.total, style: hintStyle)),
        Center(child: Text(money(store.cartTotal), style: bigMoney)),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [for (final line in lines) _line(line)]),
        ),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text(S.cash)),
            ButtonSegment(value: true, label: Text(S.onDebt)),
          ],
          selected: {_onDebt},
          onSelectionChanged: (set) => setState(() => _onDebt = set.first),
        ),
        const SizedBox(height: 8),
        if (_onDebt)
          OutlinedButton.icon(
            onPressed: _chooseCustomer,
            icon: const Icon(Icons.person_outline),
            label: Text(_customer?.name ?? S.chooseCustomer),
          )
        else
          OutlinedButton.icon(
            onPressed: () => showChangeSheet(context, store.cartTotal),
            icon: const Icon(Icons.calculate_outlined),
            label: const Text(S.countChange),
          ),
        const SizedBox(height: 16),
        SlideToPay(
          label: _onDebt ? S.slideToDebt : S.slideToPay,
          onConfirm: _pay,
        ),
      ],
    );
  }

  Widget _line(CartLine line) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.product.name, style: itemStyle),
                const SizedBox(height: 4),
                Text(money(line.total), style: hintStyle),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Убрать одну',
            onPressed: () => widget.store.changeQty(line.product, -1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${line.qty}', style: itemStyle),
          IconButton(
            tooltip: 'Добавить одну',
            onPressed: () {
              if (!widget.store.changeQty(line.product, 1)) {
                toast(context, S.noStock);
              }
            },
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
