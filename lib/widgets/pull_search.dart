import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';
import '../icons.dart';

/// На сколько надо оттянуть список, чтобы открылся поиск.
const pullDistance = 90.0;

/// Список потянули вниз от самого верха: растёт лупа, а когда палец
/// отпустили после порога, открывается поиск.
class PullToSearch extends StatefulWidget {
  const PullToSearch({super.key, required this.onSearch, required this.child});

  final VoidCallback onSearch;
  final Widget child;

  @override
  State<PullToSearch> createState() => _PullToSearchState();
}

class _PullToSearchState extends State<PullToSearch> {
  bool _fromTop = false; // жест начался, когда список уже был наверху
  double _pull = 0;

  bool _listen(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification) {
      _fromTop = n.dragDetails != null && n.metrics.extentBefore == 0;
    } else if (n is OverscrollNotification && n.dragDetails != null) {
      // Android: список упирается, движение приходит отдельно.
      if (_fromTop && n.overscroll < 0) _set(_pull - n.overscroll);
    } else if (n is ScrollUpdateNotification) {
      if (!_fromTop) return false;
      if (n.dragDetails == null) {
        _release(); // палец отпущен, список возвращается сам
      } else if (n.metrics.pixels < n.metrics.minScrollExtent) {
        _set(n.metrics.minScrollExtent - n.metrics.pixels); // iOS
      } else {
        _set(math.max(0, _pull - (n.scrollDelta ?? 0)));
      }
    } else if (n is ScrollEndNotification) {
      _release();
    }
    return false;
  }

  void _set(double value) {
    if (_pull < pullDistance && value >= pullDistance) {
      HapticFeedback.selectionClick();
    }
    setState(() => _pull = value);
  }

  void _release() {
    final open = _pull >= pullDistance;
    _fromTop = false;
    if (_pull == 0) return;
    setState(() => _pull = 0);
    if (open) widget.onSearch();
  }

  @override
  Widget build(BuildContext context) {
    final share = math.min(1.0, _pull / pullDistance);
    final ready = share >= 1;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _listen,
          child: widget.child,
        ),
        if (_pull > 0)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4 + 20 * share,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: Opacity(
                  opacity: share,
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * share,
                    child: AnimatedContainer(
                      key: const Key('pullIcon'),
                      duration: motionOf(context),
                      curve: motionCurve,
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: ready ? C.blue : C.card,
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x2615161A),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        AppIcons.search,
                        color: ready ? Colors.white : C.blue,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
