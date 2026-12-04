import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

const _size = 46.0;

/// Кружок с буквой товара летит по дуге от кнопки в корзину.
/// Рисуется поверх всего экрана и сам убирает себя в конце.
void flyToCart(
  BuildContext context, {
  required Offset from,
  required Offset to,
  required String name,
  required VoidCallback onLanded,
}) {
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(
      from: from,
      to: to,
      letter: name.characters.first.toUpperCase(),
      onDone: () {
        entry.remove();
        entry.dispose();
        onLanded();
      },
    ),
  );
  Overlay.of(context).insert(entry);
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.from,
    required this.to,
    required this.letter,
    required this.onDone,
  });

  final Offset from;
  final Offset to;
  final String letter;
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Дуга: сначала чуть вверх, потом падение в корзину.
  Offset _at(double t) {
    final top = Offset(
      (widget.from.dx + widget.to.dx) / 2,
      math.min(widget.from.dy, widget.to.dy) - 90,
    );
    final a = Offset.lerp(widget.from, top, t)!;
    final b = Offset.lerp(top, widget.to, t)!;
    return Offset.lerp(a, b, t)!;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOutCubic.transform(_controller.value);
        final center = _at(t);
        return Positioned(
          left: center.dx - _size / 2,
          top: center.dy - _size / 2,
          child: IgnorePointer(
            child: Transform.scale(
              scale: 1 - 0.6 * t,
              child: RepaintBoundary(child: child),
            ),
          ),
        );
      },
      child: Container(
        key: const Key('flight'),
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: C.blue,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x3315161A),
              blurRadius: 12,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Text(
          widget.letter,
          textScaler: TextScaler.noScaling,
          style: const TextStyle(
            fontFamily: fontName,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
