import 'package:material_ui/material_ui.dart';

import 'motion.dart';

const tabTime = Duration(milliseconds: 300);

/// Открытая вкладка въезжает с той стороны, где стоит её кнопка.
/// Сама вкладка не пересоздаётся: поиск и прокрутка сохраняются.
class TabEnter extends StatefulWidget {
  const TabEnter({
    super.key,
    required this.active,
    required this.direction,
    required this.child,
  });

  final bool active;
  final int direction; // 1 — въезжает справа, -1 — слева
  final Widget child;

  @override
  State<TabEnter> createState() => _TabEnterState();
}

class _TabEnterState extends State<TabEnter>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: tabTime,
    value: 1,
  );

  @override
  void didUpdateWidget(TabEnter old) {
    super.didUpdateWidget(old);
    if (!widget.active || old.active) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = motionCurve.transform(_controller.value);
        return Opacity(
          opacity: 0.2 + 0.8 * t,
          child: Transform.translate(
            offset: Offset(widget.direction * 28 * (1 - t), 0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
