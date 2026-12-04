import 'package:material_ui/material_ui.dart';

/// Сколько уходит удалённая строка, вместе с паузой на закрытие шторки.
const leaveTime = Duration(milliseconds: 650);

/// Удалённая строка уезжает влево, гаснет и схлопывается:
/// видно, что именно пропало из списка.
class Leaving extends StatefulWidget {
  const Leaving({super.key, required this.leaving, required this.child});

  final bool leaving;
  final Widget child;

  @override
  State<Leaving> createState() => _LeavingState();
}

class _LeavingState extends State<Leaving> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: leaveTime);

  @override
  void didUpdateWidget(Leaving old) {
    super.didUpdateWidget(old);
    if (widget.leaving == old.leaving) return;
    if (!widget.leaving) {
      _time.value = 0;
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else {
      _time.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  double _part(double from, double to) => Curves.easeInOutCubic.transform(
    ((_time.value - from) / (to - from)).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _time,
      builder: (context, child) {
        // Треть времени шторка ещё закрывается, строка стоит на месте.
        final away = _part(0.35, 0.72);
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1 - _part(0.65, 1),
            child: Opacity(
              opacity: 1 - away,
              child: FractionalTranslation(
                translation: Offset(-away, 0),
                child: child,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
