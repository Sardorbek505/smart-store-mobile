import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import 'debts_screen.dart';
import 'products_screen.dart';
import 'report_screen.dart';
import 'sale_screen.dart';
import 'scan_screen.dart';

/// Четыре вкладки внизу и круглая кнопка сканера посередине.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final Store store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  void _scan() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ScanScreen(store: widget.store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _tab,
          children: [
            ProductsScreen(store: store),
            SaleScreen(store: store),
            DebtsScreen(store: store),
            ReportScreen(store: store),
          ],
        ),
        bottomNavigationBar: _navBar(store.cartCount),
      ),
    );
  }

  Widget _navBar(int cartCount) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        height: 72,
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: BorderRadius.circular(36),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F15161A),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              _item(0, Icons.inventory_2_outlined, S.products),
              _item(1, Icons.shopping_bag_outlined, S.sale, badge: cartCount),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: IconButton.filled(
                  onPressed: _scan,
                  tooltip: S.scan,
                  iconSize: 28,
                  style: IconButton.styleFrom(fixedSize: const Size(58, 58)),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ),
              _item(2, Icons.people_outline, S.debts),
              _item(3, Icons.bar_chart, S.report),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String label, {int badge = 0}) {
    final color = _tab == index ? C.blue : C.muted;
    return Expanded(
      child: InkResponse(
        onTap: () => setState(() => _tab = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              backgroundColor: C.blue,
              label: Text('$badge'),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
