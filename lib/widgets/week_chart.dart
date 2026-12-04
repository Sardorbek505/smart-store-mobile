import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import 'common.dart';
import 'motion.dart';

/// Семь столбиков выручки. Нажали на столбик — видно сумму этого дня.
class WeekChart extends StatefulWidget {
  const WeekChart({super.key, required this.days});

  final List<DayTotal> days;

  @override
  State<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends State<WeekChart> {
  static const _height = 100.0;

  int _picked = 6; // сегодня

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final top = days.fold(1, (max, d) => math.max(max, d.total));
    final sum = days.fold(0, (sum, d) => sum + d.total);
    final picked = days[_picked];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${shortDate(picked.day)}: ${money(picked.total)}',
            style: itemStyle,
          ),
          const SizedBox(height: 4),
          Text(S.weekTotal(money(sum)), style: hintStyle),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < days.length; i++)
                Expanded(child: _bar(i, days[i], days[i].total / top)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(int index, DayTotal day, double share) {
    final picked = index == _picked;
    final name = S.weekdays[day.day.weekday - 1];
    return Semantics(
      button: true,
      selected: picked,
      label: '$name ${money(day.total)}',
      excludeSemantics: true,
      onTap: () => setState(() => _picked = index),
      child: InkWell(
        key: ValueKey('bar$index'),
        borderRadius: BorderRadius.circular(radiusS),
        onTap: () => setState(() => _picked = index),
        child: Column(
          children: [
            SizedBox(
              height: _height,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: motionOf(context),
                  curve: motionCurve,
                  width: 22,
                  height: math.max(4, _height * share),
                  decoration: BoxDecoration(
                    color: picked ? C.blue : C.blueSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              maxLines: 1,
              softWrap: false,
              style: hintStyle.copyWith(
                fontSize: 12,
                color: picked ? C.ink : C.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
