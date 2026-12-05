import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/qty_stepper.dart';
import '../widgets/receipt_print.dart';
import '../widgets/slide_to_pay.dart';
import 'qty_dialog.dart';
import 'sale_sheets.dart';
import '../icons.dart';

enum PayMethod { cash, transfer, debt }

/// Сверху прокручивается чек, снизу всегда видны сумма и оплата.
class SaleScreen extends StatefulWidget {
  const SaleScreen({super.key, required this.store, required this.onScan});

  final Store store;
  final VoidCallback onScan;

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  PayMethod _method = PayMethod.cash;
  Debtor? _customer;
  bool _swiped = false; // жест уже знают, подсказку убираем

  bool get _onDebt => _method == PayMethod.debt;

  Future<void> _pay() async {
    var customer = _customer;
    if (_onDebt && customer == null) {
      customer = await pickCustomer(context, widget.store);
      if (customer == null) return;
    }
    final lines = widget.store.cart;
    final total = widget.store.cartTotal;
    final discount = widget.store.cartDiscount;
    final int saleId;
    try {
      saleId = await widget.store.checkout(
        debtorId: _onDebt ? customer!.id : null,
        transfer: _method == PayMethod.transfer,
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
      discount: discount,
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
      _method = PayMethod.cash;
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
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                ..._addMore(),
              ],
            ),
          ),
          _payPanel(),
        ],
      ),
    );
  }

  /// Ходовые товары, которых ещё нет в чеке: добрать в одно касание.
  List<Widget> _addMore() {
    final more = [
      for (final p in widget.store.popular)
        if (widget.store.qtyInCart(p.id) == 0) p,
    ];
    if (more.isEmpty) return const [];
    return [
      const _Heading(S.addMore),
      for (final product in more)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _QuickAdd(store: widget.store, product: product),
        ),
    ];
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
                const SizedBox(width: 4),
                TextButton(
                  onPressed: () => showDiscountSheet(context, widget.store),
                  child: Text(
                    widget.store.cartDiscount == 0
                        ? S.discount
                        : '${S.discount} ${S.minus(money(widget.store.cartDiscount))}',
                  ),
                ),
                const SizedBox(width: 8),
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
              method: _method,
              onChanged: (value) => setState(() => _method = value),
            ),
            const SizedBox(height: 4),
            // Высота одна и та же: панель не прыгает при смене способа.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(child: _methodExtra(total)),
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

  Widget _methodExtra(int total) => switch (_method) {
    PayMethod.cash => TextButton.icon(
      onPressed: () => showChangeSheet(context, total),
      icon: const Icon(AppIcons.calculator, size: iconS),
      label: const Text(S.countChange),
    ),
    PayMethod.transfer => const Text(
      S.checkTransfer,
      textAlign: TextAlign.center,
      style: hintStyle,
    ),
    PayMethod.debt => TextButton.icon(
      onPressed: _chooseCustomer,
      icon: const Icon(AppIcons.person, size: iconS),
      label: Text(
        _customer?.name ?? S.chooseCustomer,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  };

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
          child: Icon(AppIcons.delete, color: Colors.white),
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
      children: [
        const Text(S.emptyCart, style: itemStyle),
        const SizedBox(height: 4),
        const Text(S.emptyCartHint, style: hintStyle),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: onScan,
          icon: const Icon(AppIcons.barcode, size: iconM),
          label: const Text(S.scanButton),
        ),
        if (store.popular.isNotEmpty) ...[
          const _Heading(S.popular),
          for (final product in store.popular)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _QuickAdd(store: store, product: product),
            ),
        ],
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: itemStyle),
  );
}

/// Товар, который кладётся в чек одним касанием.
class _QuickAdd extends StatelessWidget {
  const _QuickAdd({required this.store, required this.product});

  final Store store;
  final Product product;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => store.changeQty(product, 1),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: itemStyle),
                const SizedBox(height: 4),
                Text(money(product.price), style: hintStyle),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(AppIcons.addCircle, color: C.blue, size: iconL),
        ],
      ),
    );
  }
}

/// Переключатель способа оплаты: синяя таблетка переезжает.
class _PaymentSwitch extends StatelessWidget {
  const _PaymentSwitch({required this.method, required this.onChanged});

  final PayMethod method;
  final ValueChanged<PayMethod> onChanged;

  static const _labels = [S.cash, S.transfer, S.onDebt];

  @override
  Widget build(BuildContext context) {
    final count = PayMethod.values.length;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: C.bg,
        borderRadius: BorderRadius.circular(radiusPill),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: motionOf(context),
              curve: motionCurve,
              alignment: Alignment(-1 + 2 * method.index / (count - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                heightFactor: 1,
                child: const DecoratedBox(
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
              for (final value in PayMethod.values) _option(context, value),
            ],
          ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, PayMethod value) {
    final selected = method == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onChanged(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                // Цвет надписи меняется вместе с переездом таблетки.
                child: AnimatedDefaultTextStyle(
                  duration: motionOf(context),
                  curve: motionCurve,
                  style: itemStyle.copyWith(
                    fontFamily: fontName,
                    color: selected ? Colors.white : C.ink,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_labels[value.index]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
