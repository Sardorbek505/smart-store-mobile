import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

const dayPlan = 20000000; // план на день: 200 000 ₸ в тиынах

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final r = store.report;
    final share = r.revenue / dayPlan;
    final low = [
      for (final p in store.products)
        if (p.stock <= 3) p,
    ];
    return ScreenBody(
      title: S.report,
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: Column(
            children: [
              SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ArcPainter(share.clamp(0.0, 1.0)),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          money(r.revenue),
                          style: bigMoney.copyWith(fontSize: 30),
                        ),
                        const Text(S.revenue, style: hintStyle),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${(share * 100).round()}% ${S.plan} ${money(dayPlan)}',
                style: hintStyle,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          child: Column(
            children: [
              _row(S.cash, money(r.cash)),
              _row(S.onDebt, money(r.debt)),
              _row(S.debtPaid, money(r.debtPaid)),
              _row(S.receipts, '${r.receipts}'),
            ],
          ),
        ),
        _heading(S.topToday),
        AppCard(
          child: Column(
            children: [
              if (r.top.isEmpty) const Text(S.noSales, style: hintStyle),
              for (final t in r.top)
                _row('${t.name} × ${t.qty}', money(t.total)),
            ],
          ),
        ),
        if (low.isNotEmpty) ...[
          _heading(S.lowStock),
          AppCard(
            child: Column(
              children: [
                for (final p in low)
                  _row(p.name, '${p.stock} шт', color: C.amber),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: itemStyle),
  );

  Widget _row(String label, String value, {Color color = C.ink}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(child: Text(label, style: hintStyle.copyWith(fontSize: 14))),
        const SizedBox(width: 12),
        Text(value, style: itemStyle.copyWith(color: color)),
      ],
    ),
  );
}

/// Полукруг: серая дорожка и синяя часть — доля выполнения плана.
class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.share);

  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 14.0;
    final radius = math.min(size.width / 2, size.height) - width / 2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - width / 2),
      radius: radius,
    );
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawArc(rect, math.pi, math.pi, false, stroke(C.line));
    if (share > 0) {
      canvas.drawArc(rect, math.pi, math.pi * share, false, stroke(C.blue));
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.share != share;
}
