import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Правила движения в приложении: быстро, с торможением в конце,
/// и только в ответ на действие продавца.
const motionTime = Duration(milliseconds: 220);
const motionCurve = Curves.easeOutCubic;

/// Если в настройках телефона анимации выключены, всё меняется мгновенно.
Duration motionOf(BuildContext context, [Duration time = motionTime]) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : time;

/// Плавная замена одного вида другим: старый размывается, новый проявляется.
/// Что считать «другим», задаёт ключ ребёнка.
class Swap extends StatelessWidget {
  const Swap({
    super.key,
    required this.child,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: motionOf(context),
      switchInCurve: motionCurve,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final blur = 4 * (1 - animation.value);
          return Opacity(
            opacity: animation.value.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: 0.94 + 0.06 * animation.value,
              child: ImageFiltered(
                enabled: blur > 0.01,
                imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: child,
              ),
            ),
          );
        },
      ),
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      child: child,
    );
  }
}

/// Короткий «толчок», когда число изменилось: значок корзины заметил товар.
class Bump extends StatefulWidget {
  const Bump({super.key, required this.value, required this.child});

  final int value;
  final Widget child;

  @override
  State<Bump> createState() => _BumpState();
}

class _BumpState extends State<Bump> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.25), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.25, end: 1), weight: 65),
  ]).animate(CurvedAnimation(parent: _controller, curve: motionCurve));

  @override
  void didUpdateWidget(Bump old) {
    super.didUpdateWidget(old);
    if (widget.value > old.value && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}
