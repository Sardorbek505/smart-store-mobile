import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Сегодняшние чеки. Ошибочную продажу можно отменить.
Future<void> showReceipts(BuildContext context, Store store) {
  return showAppSheet<void>(context, S.receiptsToday, _Receipts(store: store));
}

class _Receipts extends StatefulWidget {
  const _Receipts({required this.store});

  final Store store;

  @override
  State<_Receipts> createState() => _ReceiptsState();
}

class _ReceiptsState extends State<_Receipts> {
  String? _message; // ответ на отмену: всплывашку шторка бы закрыла

  Future<void> _cancel(Receipt receipt) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(S.cancelSaleTitle),
        content: Text(S.cancelSaleText(money(receipt.total))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text(S.keep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text(S.cancelSale),
          ),
        ],
      ),
    );
    if (yes != true) return;
    var message = S.saleCancelled;
    try {
      await widget.store.cancelSale(receipt.id);
    } on StateError catch (e) {
      message = e.message;
    }
    if (mounted) setState(() => _message = message);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_message!, style: itemStyle),
            ),
          if (widget.store.receipts.isEmpty)
            const Text(S.noSales, style: hintStyle),
          for (final receipt in widget.store.receipts) _tile(receipt),
        ],
      ),
    );
  }

  Widget _tile(Receipt r) {
    final how = r.customer == null ? S.paidCash : S.boughtOnDebt(r.customer!);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(money(r.total), style: priceStyle)),
              Text(shortTime(r.at), style: hintStyle),
            ],
          ),
          const SizedBox(height: 4),
          Text(r.items, maxLines: 2, overflow: TextOverflow.ellipsis),
          Row(
            children: [
              Expanded(child: Text(how, style: hintStyle)),
              TextButton(
                onPressed: () => _cancel(r),
                child: const Text(S.undo),
              ),
            ],
          ),
          const Divider(height: 1, color: C.line),
        ],
      ),
    );
  }
}
