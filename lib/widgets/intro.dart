import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Заставка при запуске: магазин из значка прорисовывается линиями,
/// потом мы «заходим в дверь», а за ней уже открыто приложение.
/// Касанием пропускается.
class Intro extends StatefulWidget {
  const Intro({super.key, required this.child});

  final Widget child;

  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _done = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Анимации в телефоне выключены — сразу показываем приложение.
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
    } else {
      _time.forward().whenComplete(_finish);
    }
  }

  void _finish() {
    if (mounted && !_done) setState(() => _done = true);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_done)
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
            ),
            child: GestureDetector(
              key: const Key('intro'),
              onTap: _finish,
              child: CustomPaint(painter: _IntroPainter(_time)),
            ),
          ),
      ],
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter(this.time) : super(repaint: time);

  final Animation<double> time;

  static const _mark = 240.0; // ширина значка на экране
  static const _door = Offset(320, 432); // середина двери в сетке 640×640

  /// Доля пройденного отрезка [from]–[to] всей заставки.
  double _part(double from, double to, [Curve curve = Curves.easeInOutCubic]) =>
      curve.transform(((time.value - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final unit = _mark / 640;
    final origin = Offset(
      size.width / 2 - _mark / 2,
      size.height / 2 - _mark / 2 - 30,
    );
    final door = origin + _door * unit;
    final enter = _part(0.70, 1, Curves.easeInCubic);
    // Приближаемся к двери, пока она не станет больше экрана.
    final zoom = math.pow(size.longestSide / (30 * unit), enter).toDouble();

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, Paint()..color = C.blue);
    _name(canvas, size, origin.dy + _mark * 0.86);

    canvas.translate(door.dx, door.dy);
    canvas.scale(zoom);
    canvas.translate(-door.dx, -door.dy);
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(unit);
    if (enter > 0) {
      // Дверь «открывается»: сквозь неё проступает приложение.
      canvas.drawPath(
        _doorway(),
        Paint()
          ..blendMode = BlendMode.dstOut
          ..color = Colors.black.withValues(alpha: _part(0.70, 0.80)),
      );
    }
    _store(canvas);
    canvas.restore();
  }

  /// Линии магазина рисуются по очереди: крыша, навес, стены, дверь.
  void _store(Canvas canvas) {
    final pen = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void draw(Path path, double from, double to) {
      final share = _part(from, to);
      if (share == 0) return;
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * share), pen);
      }
    }

    draw(_roof(), 0.02, 0.24);
    draw(_awning(), 0.12, 0.38);
    draw(_walls(), 0.26, 0.44);
    draw(_doorway(), 0.36, 0.52);
  }

  void _name(Canvas canvas, Size size, double top) {
    final shown = _part(0.42, 0.60) * (1 - _part(0.70, 0.78));
    if (shown == 0) return;
    final text = TextPainter(
      text: TextSpan(
        text: 'Smart Store',
        style: TextStyle(
          fontFamily: fontName,
          fontSize: logoFont,
          fontWeight: FontWeight.w700,
          color: Colors.white.withValues(alpha: shown),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      Offset((size.width - text.width) / 2, top + 14 * (1 - shown)),
    );
    text.dispose();
  }

  static Path _roof() => Path()
    ..moveTo(160, 240)
    ..lineTo(231, 169)
    ..quadraticBezierTo(240, 160, 253, 160)
    ..lineTo(387, 160)
    ..quadraticBezierTo(400, 160, 409, 169)
    ..lineTo(480, 240)
    ..lineTo(160, 240);

  static Path _awning() {
    final path = Path()
      ..moveTo(160, 240)
      ..lineTo(160, 288)
      ..quadraticBezierTo(160, 320, 192, 320);
    for (var x = 192.0; x < 448; x += 64) {
      path
        ..quadraticBezierTo(x + 14, 320, x + 22, 312)
        ..quadraticBezierTo(x + 32, 302, x + 42, 312)
        ..quadraticBezierTo(x + 50, 320, x + 64, 320);
    }
    return path
      ..quadraticBezierTo(480, 320, 480, 288)
      ..lineTo(480, 240);
  }

  static Path _walls() => Path()
    ..moveTo(192, 320)
    ..lineTo(192, 448)
    ..quadraticBezierTo(192, 480, 224, 480)
    ..lineTo(416, 480)
    ..quadraticBezierTo(448, 480, 448, 448)
    ..lineTo(448, 320);

  static Path _doorway() => Path()
    ..moveTo(272, 480)
    ..lineTo(272, 416)
    ..quadraticBezierTo(272, 384, 304, 384)
    ..lineTo(336, 384)
    ..quadraticBezierTo(368, 384, 368, 416)
    ..lineTo(368, 480);

  @override
  bool shouldRepaint(_IntroPainter old) => false;
}
