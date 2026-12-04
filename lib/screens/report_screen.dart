import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/sales_chart.dart';
import 'about_sheet.dart';
import 'receipts_sheet.dart';
import '../icons.dart';

const dayPlan = 20000000; // план на день: 200 000 ₸ в тиынах

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.store, required this.visible});

  final Store store;
  final bool visible;

  /// Быстрый путь перед защитой: долгое нажатие на карточку выручки.
  Future<void> _reset(BuildContext context) async {
    if (await resetDemoData(context, store) && context.mounted) {
      toast(context, S.resetDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = store.report;
    // Те же правила, что в фильтре на «Товарах».
    List<Product> matching(StockFilter filter) => [
      for (final p in store.products)
        if (filter.matches(p.stock)) p,
    ];
    final low = matching(StockFilter.low);
    final out = matching(StockFilter.out);
    return ScreenBody(
      children: [
        Stack(
          children: [
            GestureDetector(
              onLongPress: () => _reset(context),
              child: _RevenueCard(revenue: r.revenue, visible: visible),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                tooltip: S.about,
                onPressed: () => showAboutSheet(context, store),
                icon: const Icon(AppIcons.info, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        AppCard(
          child: Column(
            children: [
              _row(S.cash, money(r.cash)),
              _row(S.paidTransfer, money(r.transfer)),
              _row(S.onDebt, money(r.debt)),
              _row(S.debtPaid, money(r.debtPaid)),
              const Divider(height: 8, color: C.line),
              _row(S.average, money(r.average)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          onTap: () => showReceipts(context, store),
          child: Row(
            children: [
              const Expanded(child: Text(S.receiptsToday, style: itemStyle)),
              Text('${r.receipts}', style: itemStyle),
              const Icon(AppIcons.next, color: C.muted),
            ],
          ),
        ),
        _heading(S.week),
        SalesChart(days: store.days),
        _heading(S.topToday),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (r.top.isEmpty) const Text(S.noSales, style: hintStyle),
              for (final t in r.top) _topRow(t),
            ],
          ),
        ),
        if (low.isNotEmpty) ..._stock(S.lowStock, low),
        if (out.isNotEmpty) ..._stock(S.filterOut, out),
      ],
    );
  }

  List<Widget> _stock(String title, List<Product> products) => [
    _heading(title),
    AppCard(
      child: Column(
        children: [
          for (final p in products)
            _row(p.name, S.pieces(p.stock), color: C.amber),
        ],
      ),
    ),
  ];

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Text(text, style: itemStyle),
  );

  Widget _row(String label, String value, {Color color = C.ink}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(label, style: hintStyle)),
        const SizedBox(width: 12),
        Text(value, style: itemStyle.copyWith(color: color)),
      ],
    ),
  );

  Widget _topRow(TopProduct t) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(S.pieces(t.qty), style: hintStyle),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(money(t.total), style: itemStyle),
      ],
    ),
  );
}

/// Дуга плана. Новую выручку показывает движением от прежней:
/// видно, сколько добавили последние продажи.
class _RevenueCard extends StatefulWidget {
  const _RevenueCard({required this.revenue, required this.visible});

  final int revenue;
  final bool visible;

  @override
  State<_RevenueCard> createState() => _RevenueCardState();
}

class _RevenueCardState extends State<_RevenueCard> {
  late double _seen = _share; // что продавец уже видел на этом экране

  double get _share => widget.revenue / dayPlan;

  @override
  Widget build(BuildContext context) {
    if (widget.visible) _seen = _share;
    return AppCard(
      color: C.blue,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      child: Column(
        children: [
          SizedBox(
            height: 124,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              // Первый показ без разгона от нуля: начало равно концу.
              tween: Tween(begin: _seen, end: _seen),
              duration: motionOf(context, const Duration(milliseconds: 700)),
              curve: motionCurve,
              builder: (context, share, child) => CustomPaint(
                painter: _ArcPainter(share.clamp(0.0, 1.0)),
                child: child,
              ),
              child: _amount(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            S.ofPlan((_share * 100).round(), money(dayPlan)),
            textAlign: TextAlign.center,
            style: hintStyle.copyWith(color: C.onBlueMuted),
          ),
        ],
      ),
    );
  }

  Widget _amount() => Align(
    alignment: Alignment.bottomCenter,
    child: SizedBox(
      width: 210,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BigAmount(
            money(widget.revenue),
            fontSize: midMoney,
            color: Colors.white,
          ),
          Text(S.revenue, style: hintStyle.copyWith(color: C.onBlueMuted)),
        ],
      ),
    ),
  );
}

/// Полукруг: бледная дорожка и белая часть, это доля выполнения плана.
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
    canvas.drawArc(rect, math.pi, math.pi, false, stroke(C.onBlueTrack));
    if (share > 0) {
      canvas.drawArc(
        rect,
        math.pi,
        math.pi * share,
        false,
        stroke(Colors.white),
      );
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.share != share;
}
