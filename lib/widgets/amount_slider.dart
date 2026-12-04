import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/quick_cash.dart';
import '../strings.dart';

/// Ползунок «сколько из долга платят». Суммы в целых тенге.
class AmountSlider extends StatelessWidget {
  const AmountSlider({
    super.key,
    required this.tenge,
    required this.max,
    required this.onChanged,
    required this.onDragging,
  });

  final int tenge;
  final int max; // весь долг
  final ValueChanged<int> onChanged;
  final ValueChanged<bool> onDragging;

  @override
  Widget build(BuildContext context) {
    if (max <= 0) return const SizedBox.shrink();
    return Slider(
      // С клавиатуры можно набрать больше долга, а ползунку так нельзя.
      value: math.min(tenge, max).toDouble(),
      max: max.toDouble(),
      semanticFormatterCallback: (value) => '${value.round()} ${S.tenge}',
      onChanged: (value) => onChanged(snapAmount(value, max)),
      onChangeStart: (_) => onDragging(true),
      onChangeEnd: (_) => onDragging(false),
    );
  }
}
