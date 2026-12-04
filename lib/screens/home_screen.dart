import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/fly_to_cart.dart';
import '../widgets/motion.dart';
import '../widgets/tab_motion.dart';
import 'debts_screen.dart';
import 'products_screen.dart';
import 'report_screen.dart';
import 'sale_screen.dart';
import 'scan_screen.dart';
import '../icons.dart';

const _saleTab = 1;
const _scanWidth = 58.0;

/// Четыре вкладки внизу и круглая кнопка сканера посередине.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final Store store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  int _direction = 1; // с какой стороны пришла вкладка
  final _cartIcon = GlobalKey();
  int _flying = 0; // товары в полёте: значок посчитает их после посадки
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Вернулись в приложение на следующий день: отчёт должен пересчитаться.
    _lifecycle = AppLifecycleListener(onResume: widget.store.reload);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _select(int tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (tab == _tab) return;
    setState(() {
      _direction = tab > _tab ? 1 : -1;
      _tab = tab;
    });
  }

  void _flyToCart(BuildContext button, String name) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final from = button.findRenderObject();
    final to = _cartIcon.currentContext?.findRenderObject();
    // Открыта клавиатура: панели внизу нет, лететь некуда.
    if (from is! RenderBox || to is! RenderBox) return;
    setState(() => _flying++);
    flyToCart(
      context,
      from: from.localToGlobal(from.size.center(Offset.zero)),
      to: to.localToGlobal(to.size.center(Offset.zero)),
      name: name,
      onLanded: () {
        if (mounted) setState(() => _flying--);
      },
    );
  }

  Future<void> _scan() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final toSale = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScanScreen(store: widget.store)),
    );
    if (toSale == true && mounted) _select(_saleTab);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Кнопка «назад» с любой вкладки ведёт на «Товары», а не закрывает всё.
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              _page(0, ProductsScreen(store: store, onAdded: _flyToCart)),
              _page(1, SaleScreen(store: store, onScan: _scan)),
              _page(2, DebtsScreen(store: store)),
              _page(3, ReportScreen(store: store, visible: _tab == 3)),
            ],
          ),
          bottomNavigationBar: keyboardOpen
              ? null
              : _navBar(math.max(0, store.cartCount - _flying)),
        ),
      ),
    );
  }

  Widget _page(int index, Widget child) =>
      TabEnter(active: _tab == index, direction: _direction, child: child);

  /// Подложка под открытой вкладкой переезжает к новой кнопке.
  Widget _marker() => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - _scanWidth) / 4;
      final left = _tab * width + (_tab > 1 ? _scanWidth : 0);
      return Stack(
        children: [
          AnimatedPositioned(
            key: const Key('tabMarker'),
            duration: motionOf(context, tabTime),
            curve: motionCurve,
            left: left + 2,
            top: 6,
            bottom: 6,
            width: width - 4,
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                color: C.blueSoft,
                shape: StadiumBorder(),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _navBar(int cartCount) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      // Свой слой: прокрутка списка не перерисовывает панель.
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: C.card,
            border: Border(top: BorderSide(color: C.line)),
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Stack(
                  fit: StackFit.expand,
                  children: [_marker(), _buttons(cartCount)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttons(int cartCount) => Material(
    type: MaterialType.transparency,
    child: Row(
      children: [
        _item(0, AppIcons.products, AppIcons.productsOn, S.products),
        _item(1, AppIcons.sale, AppIcons.saleOn, S.sale, badge: cartCount),
        IconButton.filled(
          onPressed: _scan,
          tooltip: S.scan,
          style: IconButton.styleFrom(fixedSize: const Size(_scanWidth, 52)),
          icon: const Icon(AppIcons.barcode, size: iconL),
        ),
        _item(2, AppIcons.debts, AppIcons.debtsOn, S.debts),
        _item(3, AppIcons.report, AppIcons.reportOn, S.report),
      ],
    ),
  );

  Widget _item(
    int index,
    IconData icon,
    IconData filled,
    String label, {
    int badge = 0,
  }) {
    final color = _tab == index ? C.blue : C.muted;
    return Expanded(
      child: InkResponse(
        onTap: () => _select(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Bump(
              key: index == _saleTab ? _cartIcon : null,
              value: badge,
              child: Badge(
                isLabelVisible: badge > 0,
                backgroundColor: C.blue,
                label: Text('$badge'),
                child: Icon(_tab == index ? filled : icon, color: color),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
              style: captionStyle.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
