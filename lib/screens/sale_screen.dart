import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/barcode_icon.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/qty_stepper.dart';
import '../widgets/receipt_print.dart';
import '../widgets/slide_to_pay.dart';
import 'qty_dialog.dart';
import 'sale_sheets.dart';

/// Сверху прокручивается чек, снизу всегда видны сумма и оплата.
class SaleScreen extends StatefulWidget {
  const SaleScreen({super.key, required this.store, required this.onScan});

  final Store store;
  final VoidCallback onScan;

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  bool _onDebt = false;
  Debtor? _customer;
  bool _swiped = false; // жест уже знают, подсказку убираем

  Future<void> _pay() async {
    var customer = _customer;
    if (_onDebt && customer == null) {
      customer = await pickCustomer(context, widget.store);
      if (customer == null) return;
    }
    final lines = widget.store.cart;
    final total = widget.store.cartTotal;
    final int saleId;
    try {
      saleId = await widget.store.checkout(
        debtorId: _onDebt ? customer!.id : null,
      );
    } on StateError catch (e) {
      if (mounted) toast(context, e.message);
      return;
    }
    if (!mounted) return;
    final title = _onDebt ? S.debtDone : S.saleDone;
    // «Отменить» показываем, когда чек ушёл: иначе он закрывал бы кнопку.
    showPrintedReceipt(
      context,
      title: title,
      lines: lines,
      total: total,
      onClosed: () {
        if (!mounted) return;
        toast(
          context,
          title,
          actionLabel: S.undo,
          onAction: () => _undo(saleId),
        );
      },
    );
    setState(() {
      _customer = null;
      _onDebt = false;
    });
  }

  Future<void> _undo(int saleId) async {
    try {
      await widget.store.cancelSale(saleId);
      if (mounted) toast(context, S.saleCancelled);
    } on StateError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _chooseCustomer() async {
    final picked = await pickCustomer(context, widget.store);
    if (picked != null && mounted) setState(() => _customer = picked);
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.store.cart;
    if (lines.isEmpty) {
      return _EmptyCart(store: widget.store, onScan: widget.onScan);
    }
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
                  child: AnimatedSize(
                    duration: motionOf(context),
                    curve: motionCurve,
                    alignment: Alignment.topCenter,
                    child: Column(
                      children: [for (final line in lines) _swipable(line)],
                    ),
                  ),
                ),
                if (!_swiped) ...const [
                  SizedBox(height: 8),
                  Text(
                    S.swipeHint,
                    textAlign: TextAlign.center,
                    style: hintStyle,
                  ),
                ],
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
                    child: BigAmount(
                      money(total),
                      fontSize: midMoney,
                      rolling: total,
                    ),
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

  /// Строку смахнули влево: товар убран, но это можно вернуть.
  void _remove(CartLine line) {
    widget.store.setQty(line.product, 0);
    setState(() => _swiped = true);
    toast(
      context,
      S.removedFromCart,
      actionLabel: S.undo,
      onAction: () => widget.store.setQty(line.product, line.qty),
    );
  }

  Widget _swipable(CartLine line) => Dismissible(
    key: ValueKey(line.product.id),
    direction: DismissDirection.endToStart,
    onDismissed: (_) => _remove(line),
    background: const ColoredBox(
      color: C.red,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: 24),
          child: Icon(Icons.delete_outline, color: Colors.white),
        ),
      ),
    ),
    child: ColoredBox(color: C.card, child: _line(line)),
  );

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
          QtyStepper(
            qty: line.qty,
            onType: () => showQtyDialog(context, widget.store, line.product),
            onChange: (delta) {
              if (!widget.store.changeQty(line.product, delta)) {
                toast(context, S.noStock);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Пустая корзина: отсканировать или взять ходовой товар в одно касание.
class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.store, required this.onScan});

  final Store store;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return ScreenBody(
      title: S.sale,
      children: [
        const Text(S.emptyCart, style: itemStyle),
        const SizedBox(height: 4),
        const Text(S.emptyCartHint, style: hintStyle),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onScan,
          icon: const BarcodeIcon(size: 22),
          label: const Text(S.scanButton),
        ),
        if (store.popular.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
            child: Text(S.popular, style: itemStyle),
          ),
          for (final product in store.popular)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _popular(product),
            ),
        ],
      ],
    );
  }

  Widget _popular(Product p) {
    return AppCard(
      onTap: () => store.changeQty(p, 1),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: itemStyle),
                const SizedBox(height: 4),
                Text(money(p.price), style: hintStyle),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.add_circle, color: C.blue, size: 28),
        ],
      ),
    );
  }
}

/// Переключатель «Наличные / В долг»: синяя таблетка переезжает.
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
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: motionOf(context),
              curve: motionCurve,
              alignment: onDebt ? Alignment.centerRight : Alignment.centerLeft,
              child: const FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: C.blue,
                    shape: StadiumBorder(),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              _option(context, S.cash, false),
              _option(context, S.onDebt, true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, String label, bool value) {
    final selected = onDebt == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onChanged(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              // Цвет надписи меняется вместе с переездом таблетки.
              child: AnimatedDefaultTextStyle(
                duration: motionOf(context),
                curve: motionCurve,
                style: itemStyle.copyWith(
                  fontFamily: fontName,
                  color: selected ? Colors.white : C.ink,
                ),
                child: Text(label, textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
