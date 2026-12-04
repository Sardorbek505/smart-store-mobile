import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme.dart';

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
          child: Text('$qty', textAlign: TextAlign.center, style: itemStyle),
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
    if (qty == 0) {
      return IconButton.filledTonal(
        tooltip: S.toCart,
        onPressed: enabled ? () => onChange(1) : null,
        icon: const Icon(Icons.add_shopping_cart),
      );
    }
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: C.blueSoft,
        shape: StadiumBorder(),
      ),
      child: QtyStepper(qty: qty, onChange: onChange),
    );
  }
}
