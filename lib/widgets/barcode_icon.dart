import 'package:material_ui/material_ui.dart';

/// Значок «штрихкод в рамке»: в наборе Material такого нет.
class BarcodeIcon extends StatelessWidget {
  const BarcodeIcon({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    return CustomPaint(size: Size.square(size), painter: _Painter(color));
  }
}

class _Painter extends CustomPainter {
  const _Painter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 28; // всё нарисовано в сетке 28×28
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2 * u;

    // Уголки рамки: левый верхний и ещё три отражением.
    for (final (sx, sy) in [(1, 1), (-1, 1), (1, -1), (-1, -1)]) {
      Offset at(double x, double y) =>
          Offset((14 + sx * (x - 14)) * u, (14 + sy * (y - 14)) * u);
      canvas.drawLine(at(2, 2), at(7, 2), line);
      canvas.drawLine(at(2, 2), at(2, 7), line);
    }

    // Полоски штрихкода: положение и толщина.
    final bar = Paint()..color = color;
    for (final (x, w) in [
      (7.0, 2.6),
      (11.0, 1.2),
      (13.8, 2.6),
      (18.0, 1.2),
      (20.0, 1.2),
    ]) {
      canvas.drawRect(Rect.fromLTWH(x * u, 8 * u, w * u, 12 * u), bar);
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.color != color;
}
