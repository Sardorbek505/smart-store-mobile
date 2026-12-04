import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import 'common.dart';

/// Крупная сумма и цифровая клавиатура. Сумму вводят в целых тенге.
class AmountPad extends StatelessWidget {
  const AmountPad({
    super.key,
    required this.tenge,
    required this.onChanged,
    this.tooMuch = false,
    this.roll = true,
  });

  final int tenge;
  final bool tooMuch;
  final bool roll; // крутить цифры при изменении
  final ValueChanged<int> onChanged;

  static const _limit = 100000000;
  static const _keys = [
    '1', '2', '3', '4', '5', '6', '7', '8', '9', '00', '0', '<', //
  ];

  void _press(String key) {
    final next = key == '<' ? tenge ~/ 10 : int.parse('$tenge$key');
    if (next < _limit) onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BigAmount(
          money(tenge * 100),
          color: tooMuch ? C.red : C.ink,
          rolling: roll ? tenge * 100 : null,
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.2,
          children: [
            for (final key in _keys)
              InkWell(
                borderRadius: BorderRadius.circular(radiusS),
                onTap: () => _press(key),
                child: Center(
                  child: key == '<'
                      ? const Icon(
                          Icons.backspace_outlined,
                          semanticLabel: S.erase,
                        )
                      : Text(
                          key,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
