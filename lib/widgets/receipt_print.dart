import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import 'common.dart';

/// После оплаты из щели «выезжает» чек и на нём рисуется галочка.
/// Уходит сам, можно закрыть касанием; после этого вызывается [onClosed].
void showPrintedReceipt(
  BuildContext context, {
  required String title,
  required List<CartLine> lines,
  required int total,
  int discount = 0,
  required VoidCallback onClosed,
}) {
  if (MediaQuery.disableAnimationsOf(context)) {
    onClosed();
    return;
  }
  HapticFeedback.heavyImpact();
  late final OverlayEntry entry;
  var open = true;
  void close() {
    if (!open) return;
    open = false;
    entry.remove();
    onClosed();
  }

  entry = OverlayEntry(
    builder: (_) => _PrintedReceipt(
      title: title,
      lines: lines,
      total: total,
      discount: discount,
      onDone: close,
    ),
  );
  Overlay.of(context).insert(entry);
}

class _PrintedReceipt extends StatefulWidget {
  const _PrintedReceipt({
    required this.title,
    required this.lines,
    required this.total,
    required this.discount,
    required this.onDone,
  });

  final String title;
  final List<CartLine> lines;
  final int total;
  final int discount;
  final VoidCallback onDone;

  @override
  State<_PrintedReceipt> createState() => _PrintedReceiptState();
}

class _PrintedReceiptState extends State<_PrintedReceipt>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    _time.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  /// Доля пройденного отрезка [from]–[to] всей анимации.
  double _part(double from, double to, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_time.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onDone,
      child: AnimatedBuilder(
        animation: _time,
        builder: (context, _) {
          final shown = _part(0, 0.1) * (1 - _part(0.87, 1));
          return Opacity(
            opacity: shown,
            child: Material(
              color: C.scrim,
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: RepaintBoundary(
                      child: _slot(_paper(), _part(0.03, 0.36)),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Тёмная щель принтера и бумага, выезжающая из-под неё.
  Widget _slot(Widget paper, double out) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: C.ink,
            borderRadius: BorderRadius.circular(radiusSlot),
          ),
        ),
        ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: out,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: paper,
            ),
          ),
        ),
      ],
    );
  }

  Widget _paper() {
    const limit = 4;
    final more = widget.lines.length - limit;
    return ClipPath(
      clipper: const _TornEdge(),
      child: Container(
        color: C.card,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 30, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: CustomPaint(
                foregroundPainter: _Burst(_part(0.50, 0.76, Curves.linear)),
                child: CustomPaint(
                  size: const Size.square(56),
                  painter: _Check(_part(0.34, 0.56)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(widget.title, textAlign: TextAlign.center, style: itemStyle),
            BigAmount(money(widget.total), fontSize: midMoney),
            const SizedBox(height: 8),
            const Divider(height: 1, color: C.line),
            const SizedBox(height: 8),
            for (final line in widget.lines.take(limit)) _line(line),
            if (more > 0) Text(S.andMore(more), style: hintStyle),
            if (widget.discount > 0)
              _row(S.discount, S.minus(money(widget.discount))),
          ],
        ),
      ),
    );
  }

  Widget _line(CartLine line) =>
      _row('${line.product.name} × ${line.qty}', money(line.total));

  Widget _row(String name, String sum) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: hintStyle,
          ),
        ),
        const SizedBox(width: 8),
        Text(sum, style: hintStyle),
      ],
    ),
  );
}

/// Зубчатый край оторванной чековой ленты.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const tooth = 7.0;
    final count = math.max(1, (size.width / (tooth * 2)).round());
    final step = size.width / count;
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - tooth);
    for (var i = count; i > 0; i--) {
      path
        ..lineTo(step * (i - 0.5), size.height)
        ..lineTo(step * (i - 1), size.height - tooth);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}

/// Зелёный круг и галочка, которая дорисовывается.
class _Check extends CustomPainter {
  const _Check(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, size.width / 2, Paint()..color = C.green);
    if (progress == 0) return;
    final tick = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.37);
    final metric = tick.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Check old) => old.progress != progress;
}

/// Короткая вспышка точек вокруг галочки: оплата прошла.
class _Burst extends CustomPainter {
  const _Burst(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    const count = 10;
    final center = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(progress);
    for (var i = 0; i < count; i++) {
      final angle = 2 * math.pi * i / count + 0.3;
      // Через одну: дальше и крупнее, ближе и мельче.
      final far = i.isEven;
      final distance = size.width / 2 + 4 + (far ? 26 : 16) * out;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * distance,
        (far ? 4.0 : 3.0) * (1 - 0.6 * progress),
        Paint()
          ..color = (far ? C.green : C.blue).withValues(alpha: 1 - progress),
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) => old.progress != progress;
}
