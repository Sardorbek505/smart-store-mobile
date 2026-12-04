import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';
import '../icons.dart';

/// Кнопка «проведи, чтобы подтвердить»: случайным касанием не оплатить.
class SlideToPay extends StatefulWidget {
  const SlideToPay({super.key, required this.label, required this.onConfirm});

  final String label;
  final Future<void> Function() onConfirm;

  @override
  State<SlideToPay> createState() => _SlideToPayState();
}

class _SlideToPayState extends State<SlideToPay> {
  static const _height = 64.0;
  static const _knob = 56.0;
  static const _enough = 0.85;

  double _position = 0; // 0 — слева, 1 — доведён до конца
  bool _dragging = false;
  bool _busy = false;

  Future<void> _release() async {
    if (_position < _enough) {
      setState(() {
        _dragging = false;
        _position = 0;
      });
      return;
    }
    await _confirm();
  }

  Future<void> _confirm() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _dragging = false;
      _position = 1;
    });
    try {
      await widget.onConfirm();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _position = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final track = box.maxWidth - _knob - 8;
        return Semantics(
          button: true,
          label: widget.label,
          onTap: _confirm,
          child: GestureDetector(
            onHorizontalDragUpdate: (d) {
              if (_busy) return;
              final next = (_position + d.delta.dx / track).clamp(0.0, 1.0);
              // Щелчок: можно отпускать.
              if (_position < _enough && next >= _enough) {
                HapticFeedback.selectionClick();
              }
              setState(() {
                _dragging = true;
                _position = next;
              });
            },
            onHorizontalDragEnd: (_) => _release(),
            child: Container(
              height: _height,
              decoration: BoxDecoration(
                color: C.green,
                borderRadius: BorderRadius.circular(_height / 2),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: Duration(milliseconds: _dragging ? 0 : 220),
                    curve: motionCurve,
                    left: 4,
                    top: 4,
                    width: _knob + _position * track,
                    height: _knob,
                    child: const DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Color(0x33000000),
                        shape: StadiumBorder(),
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: _knob),
                      child: Opacity(
                        opacity: 1 - _position,
                        child: Text(
                          widget.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: Duration(milliseconds: _dragging ? 0 : 220),
                    curve: Curves.easeOutCubic,
                    left: 4 + _position * track,
                    top: 4,
                    child: Container(
                      width: _knob,
                      height: _knob,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Swap(
                        child: Icon(
                          _position >= _enough
                              ? AppIcons.done
                              : AppIcons.forward,
                          key: ValueKey(_position >= _enough),
                          color: C.green,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
