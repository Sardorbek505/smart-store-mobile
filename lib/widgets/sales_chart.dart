import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import 'common.dart';
import 'motion.dart';

const _week = 7;
const _barHeight = 100.0;
const _morphTime = Duration(milliseconds: 420);

/// Столбики выручки за 7 или 30 дней. При переключении столбики не
/// пропадают: последние семь сжимаются, а прошлые дни въезжают слева.
class SalesChart extends StatefulWidget {
  const SalesChart({super.key, required this.days});

  final List<DayTotal> days; // по порядку, последний — сегодня

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart>
    with SingleTickerProviderStateMixin {
  late final _morph = AnimationController(vsync: this, duration: _morphTime);
  bool _month = false;
  int? _picked; // null — сегодня
  bool _scrubbing = false; // палец ведёт по графику

  int get _older => math.max(0, widget.days.length - _week);
  int get _index => _picked ?? widget.days.length - 1;

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  void _show(bool month) {
    setState(() {
      _month = month;
      if (!month && _index < _older) _picked = null;
    });
    final target = month ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _morph.value = target;
    } else {
      _morph.animateTo(target, curve: motionCurve);
    }
  }

  void _pick(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _picked = index);
  }

  /// Палец ведёт по графику: выбирается день под пальцем. В неделе на
  /// графике семь последних дней, в месяце — все.
  void _scrub(double x, double width) {
    final first = _month ? 0 : _older;
    final count = widget.days.length - first;
    _pick(first + (x / width * count).floor().clamp(0, count - 1));
  }

  int _max(Iterable<DayTotal> days) =>
      days.fold(1, (max, d) => math.max(max, d.total));

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final shown = _month ? days : days.sublist(_older);
    final sum = shown.fold(0, (sum, d) => sum + d.total);
    final picked = days[_index];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Сумма дня крутится барабаном, пока палец ведёт по графику.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${shortDate(picked.day)}: ', style: itemStyle),
                RollingNumber(
                  money(picked.total),
                  value: picked.total,
                  style: itemStyle.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(S.periodTotal(money(sum)), style: hintStyle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [_chip(S.days7, false), _chip(S.days30, true)],
          ),
          const SizedBox(height: 12),
          _chart(),
        ],
      ),
    );
  }

  Widget _chip(String label, bool month) => ChoiceChip(
    label: Text(label),
    selected: _month == month,
    showCheckmark: false,
    shape: const StadiumBorder(),
    side: BorderSide.none,
    backgroundColor: C.bg,
    selectedColor: C.blue,
    labelStyle: TextStyle(
      fontFamily: fontName,
      fontWeight: FontWeight.w600,
      color: _month == month ? Colors.white : C.ink,
    ),
    onSelected: (_) => _show(month),
  );

  Widget _chart() {
    final labels = MediaQuery.textScalerOf(context).scale(12) * 1.7;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return GestureDetector(
          key: const Key('chart'),
          behavior: HitTestBehavior.opaque,
          onTapUp: _month ? (d) => _scrub(d.localPosition.dx, width) : null,
          onHorizontalDragStart: (d) {
            setState(() => _scrubbing = true);
            _scrub(d.localPosition.dx, width);
          },
          onHorizontalDragUpdate: (d) => _scrub(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) => setState(() => _scrubbing = false),
          onHorizontalDragCancel: () => setState(() => _scrubbing = false),
          child: SizedBox(
            height: _barHeight + 6 + labels,
            child: AnimatedBuilder(
              animation: _morph,
              builder: (context, _) => Stack(
                clipBehavior: Clip.hardEdge,
                children: [..._bars(width, labels), _dates(labels)],
              ),
            ),
          ),
        );
      },
    );
  }

  /// t = 0 — видна неделя, t = 1 — весь месяц.
  List<Widget> _bars(double width, double labels) {
    final days = widget.days;
    final t = _morph.value;
    final unit = width / (days.length - _older + _older * t);
    final top = lerpDouble(_max(days.sublist(_older)), _max(days), t)!;
    final result = <Widget>[];
    var left = 0.0;
    for (var i = 0; i < days.length; i++) {
      final old = i < _older;
      final slot = old ? unit * t : unit;
      if (slot > 0.5) {
        result.add(
          Positioned(
            left: left,
            width: slot,
            top: 0,
            bottom: 0,
            child: Opacity(
              opacity: old ? t.clamp(0.0, 1.0) : 1,
              child: _bar(i, slot, math.min(1, days[i].total / top), labels),
            ),
          ),
        );
      }
      left += slot;
    }
    return result;
  }

  Widget _bar(int index, double slot, double share, double labels) {
    final day = widget.days[index];
    final picked = index == _index;
    final name = S.weekdays[day.day.weekday - 1];
    final namesShown = (1 - _morph.value * 2).clamp(0.0, 1.0);
    final column = Column(
      children: [
        SizedBox(
          height: _barHeight,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              // Под пальцем подсветка не должна отставать от даты.
              duration: _morph.isAnimating || _scrubbing
                  ? Duration.zero
                  : motionOf(context),
              curve: motionCurve,
              width: math.min(22, slot * 0.7),
              height: math.max(4, _barHeight * share),
              decoration: BoxDecoration(
                // Тонкие столбики месяца чуть темнее, иначе их не видно.
                color: picked
                    ? C.blue
                    : Color.lerp(
                        C.blueSoft,
                        C.blue.withValues(alpha: 0.35),
                        _morph.value,
                      ),
                borderRadius: BorderRadius.circular(math.min(6, slot * 0.25)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Прошлым дням подписи не нужны: в узком столбике они слипаются.
        if (namesShown > 0 && index >= _older)
          Opacity(
            opacity: namesShown,
            child: Text(
              name,
              maxLines: 1,
              softWrap: false,
              style: hintStyle.copyWith(
                fontSize: 12,
                color: picked ? C.ink : C.muted,
              ),
            ),
          ),
      ],
    );
    return Semantics(
      button: true,
      selected: picked,
      label: '${shortDate(day.day)} ${money(day.total)}',
      excludeSemantics: true,
      onTap: () => _pick(index),
      child: _month
          ? column
          : InkWell(
              key: ValueKey('bar${index - _older}'),
              borderRadius: BorderRadius.circular(radiusS),
              onTap: () => _pick(index),
              child: column,
            ),
    );
  }

  /// Под месяцем вместо дней недели — даты начала, середины и конца.
  Widget _dates(double labels) {
    final days = widget.days;
    final opacity = (_morph.value * 2 - 1).clamp(0.0, 1.0);
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: labels,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final i in [0, days.length ~/ 2, days.length - 1])
                Text(
                  shortDate(days[i].day),
                  style: hintStyle.copyWith(fontSize: 12),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
