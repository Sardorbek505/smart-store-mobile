import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme.dart';
import 'motion.dart';
import '../icons.dart';

/// «− 3 +»: сколько штук в корзине.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onChange,
    required this.onType,
  });

  final int qty;
  final ValueChanged<int> onChange; // +1 или −1
  final VoidCallback onType; // нажали на число: ввести вручную

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: S.removeOne,
          onPressed: () => onChange(-1),
          icon: const Icon(AppIcons.remove),
        ),
        Tooltip(
          message: S.qtyTitle,
          child: InkWell(
            borderRadius: BorderRadius.circular(radiusS),
            onTap: onType,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: RollingNumber(
                  '$qty',
                  value: qty,
                  style: itemStyle.copyWith(
                    fontSize: 17,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: S.addOne,
          onPressed: () => onChange(1),
          icon: const Icon(AppIcons.add),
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
    required this.onType,
  });

  final int qty;
  final bool enabled;
  final ValueChanged<int> onChange;
  final VoidCallback onType;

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
    icon: const Icon(AppIcons.addToCart),
  );

  Widget _counter() => DecoratedBox(
    key: const ValueKey('counter'),
    decoration: const ShapeDecoration(
      color: C.blueSoft,
      shape: StadiumBorder(),
    ),
    child: QtyStepper(qty: qty, onChange: onChange, onType: onType),
  );
}
