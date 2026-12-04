import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'product_form.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.store});

  final Store store;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _manual = TextEditingController();
  String _code = '';

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  void _found(String code) {
    if (code.isEmpty || code == _code) return;
    setState(() => _code = code);
  }

  void _onDetect(BarcodeCapture capture) {
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value != null) _found(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(S.scan), backgroundColor: C.bg),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(radiusL),
            child: SizedBox(
              height: 300,
              child: MobileScanner(
                onDetect: _onDetect,
                errorBuilder: (context, error) => const ColoredBox(
                  color: C.ink,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        S.noCamera,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _manual,
            keyboardType: TextInputType.number,
            onSubmitted: (v) => _found(v.trim()),
            decoration: InputDecoration(
              hintText: S.manualCode,
              suffixIcon: IconButton(
                tooltip: S.find,
                icon: const Icon(Icons.search),
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  _found(_manual.text.trim());
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_code.isNotEmpty)
            ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) =>
                  _result(widget.store.findByBarcode(_code)),
            ),
        ],
      ),
    );
  }

  Widget _result(Product? product) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(product?.name ?? S.notFound, style: itemStyle),
          const SizedBox(height: 6),
          Text(
            product == null
                ? _code
                : '${money(product.price)} · на складе ${product.stock} шт',
            style: hintStyle,
          ),
          const SizedBox(height: 12),
          if (product == null)
            FilledButton(
              onPressed: () =>
                  showProductForm(context, widget.store, barcode: _code),
              child: const Text(S.addIt),
            )
          else
            FilledButton(
              onPressed: product.stock == 0
                  ? null
                  : () => toast(
                      context,
                      widget.store.changeQty(product, 1) ? S.added : S.noStock,
                    ),
              child: const Text(S.toCart),
            ),
        ],
      ),
    );
  }
}
