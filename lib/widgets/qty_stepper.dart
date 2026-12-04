import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme.dart';
import 'motion.dart';

/// «− 3 +»: сколько штук в корзине.
class QtyStepper extends StatelessWidget {
  const QtyStepper({super.key, required this.qty, required this.onChange});

  final int qty;
  final ValueChanged<int> onChange; // +1 или −1

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: S.removeOne,
          onPressed: () => onChange(-1),
          icon: const Icon(Icons.remove),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 22),
          child: Swap(
            child: Text(
              '$qty',
              key: ValueKey(qty),
              textAlign: TextAlign.center,
              style: itemStyle,
            ),
          ),
        ),
        IconButton(
          tooltip: S.addOne,
          onPressed: () => onChange(1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

/// Кнопка корзины на карточке товара; после добавления — счётчик.
class CartControl extends StatelessWidget {
  const CartControl({
    super.key,
    required this.qty,
    required this.enabled,
    required this.onChange,
  });

  final int qty;
  final bool enabled;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: motionOf(context),
      curve: motionCurve,
      alignment: Alignment.centerRight,
      child: Swap(
        alignment: Alignment.centerRight,
        child: qty == 0 ? _button() : _counter(),
      ),
    );
  }

  Widget _button() => IconButton.filledTonal(
    key: const ValueKey('button'),
    tooltip: S.toCart,
    onPressed: enabled ? () => onChange(1) : null,
    icon: const Icon(Icons.add_shopping_cart),
  );

  Widget _counter() => DecoratedBox(
    key: const ValueKey('counter'),
    decoration: const ShapeDecoration(
      color: C.blueSoft,
      shape: StadiumBorder(),
    ),
    child: QtyStepper(qty: qty, onChange: onChange),
  );
}
