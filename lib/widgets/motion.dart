import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Правила движения в приложении: быстро, с торможением в конце,
/// и только в ответ на действие продавца.
const motionTime = Duration(milliseconds: 200);
// Быстрый старт и мягкая остановка: сильнее стандартного ease-out.
const motionCurve = Cubic(0.23, 1, 0.32, 1);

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
    duration: const Duration(milliseconds: 260),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.18), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.18, end: 1), weight: 65),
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

/// Число, которое «крутится» как барабан: меняются только изменившиеся
/// цифры. Выросло — новые выезжают снизу, уменьшилось — сверху.
class RollingNumber extends StatefulWidget {
  const RollingNumber(
    this.text, {
    super.key,
    required this.value,
    required this.style,
  });

  final String text; // что показать, например «64 550 ₸»
  final int value; // по нему понятно, выросло число или уменьшилось
  final TextStyle style;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber> {
  bool _up = true;

  @override
  void didUpdateWidget(RollingNumber old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) _up = widget.value > old.value;
  }

  @override
  Widget build(BuildContext context) {
    final chars = widget.text.characters.toList();
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Разряды считаем справа: единицы всегда остаются единицами.
          for (var i = 0; i < chars.length; i++)
            _slot(context, chars[i], chars.length - i),
        ],
      ),
    );
  }

  Widget _slot(BuildContext context, String char, int place) {
    return ClipRect(
      key: ValueKey(place),
      child: AnimatedSwitcher(
        duration: motionOf(context, const Duration(milliseconds: 240)),
        switchInCurve: motionCurve,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final incoming = child.key == ValueKey(char);
          final from = (_up ? 0.8 : -0.8) * (incoming ? 1 : -1);
          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              final away = 1 - animation.value;
              return FractionalTranslation(
                translation: Offset(0, from * away),
                child: Opacity(
                  opacity: animation.value.clamp(0.0, 1.0),
                  child: ImageFiltered(
                    enabled: away > 0.01,
                    imageFilter: ImageFilter.blur(sigmaY: 3 * away),
                    child: child,
                  ),
                ),
              );
            },
          );
        },
        child: Text(
          char,
          key: ValueKey(char),
          style: char == '₸' ? currencyStyle(widget.style) : widget.style,
        ),
      ),
    );
  }
}
