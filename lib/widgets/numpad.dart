import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';

/// Крупная сумма и цифровая клавиатура. Сумму вводят в целых тенге.
class AmountPad extends StatelessWidget {
  const AmountPad({super.key, required this.tenge, required this.onChanged});

  final int tenge;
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
        Text(money(tenge * 100), style: bigMoney),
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
                          semanticLabel: 'Стереть',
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
