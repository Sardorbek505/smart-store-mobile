import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/slide_to_pay.dart';
import 'sale_sheets.dart';

/// Сверху прокручивается чек, снизу всегда видны сумма и оплата.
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
    if (picked != null && mounted) setState(() => _customer = picked);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.store.cart;
    if (lines.isEmpty) return const _EmptyCart();
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: ScreenTitle(S.sale),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [for (final line in lines) _line(line)],
                  ),
                ),
              ],
            ),
          ),
          _payPanel(),
        ],
      ),
    );
  }

  Widget _payPanel() {
    final total = widget.store.cartTotal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(S.total, style: hintStyle),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: BigAmount(money(total), fontSize: 32),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _PaymentSwitch(
              onDebt: _onDebt,
              onChanged: (value) => setState(() => _onDebt = value),
            ),
            const SizedBox(height: 4),
            if (_onDebt)
              TextButton.icon(
                onPressed: _chooseCustomer,
                icon: const Icon(Icons.person_outline),
                label: Text(
                  _customer?.name ?? S.chooseCustomer,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            else
              TextButton.icon(
                onPressed: () => showChangeSheet(context, total),
                icon: const Icon(Icons.calculate_outlined),
                label: const Text(S.countChange),
              ),
            const SizedBox(height: 4),
            SlideToPay(
              label: _onDebt ? S.slideToDebt : S.slideToPay,
              onConfirm: _pay,
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(CartLine line) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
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
            tooltip: S.removeOne,
            onPressed: () => widget.store.changeQty(line.product, -1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${line.qty}', style: itemStyle),
          IconButton(
            tooltip: S.addOne,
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

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return const ScreenBody(
      title: S.sale,
      children: [
        SizedBox(height: 100),
        Icon(Icons.shopping_bag_outlined, size: 48, color: C.muted),
        SizedBox(height: 12),
        Text(S.emptyCart, textAlign: TextAlign.center, style: itemStyle),
        SizedBox(height: 4),
        Text(S.emptyCartHint, textAlign: TextAlign.center, style: hintStyle),
      ],
    );
  }
}

/// Переключатель «Наличные / В долг».
class _PaymentSwitch extends StatelessWidget {
  const _PaymentSwitch({required this.onDebt, required this.onChanged});

  final bool onDebt;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(children: [_option(S.cash, false), _option(S.onDebt, true)]),
    );
  }

  Widget _option(String label, bool value) {
    final selected = onDebt == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? C.blue : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onChanged(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: itemStyle.copyWith(
                  color: selected ? Colors.white : C.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
