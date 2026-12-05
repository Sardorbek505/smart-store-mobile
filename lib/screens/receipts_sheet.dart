import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/contact.dart';
import '../data/models.dart';
import '../data/receipt_text.dart';
import '../data/store.dart';
import '../format.dart';
import '../icons.dart';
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

  String _how(Receipt r) {
    final how = _method(r);
    return r.discount == 0 ? how : S.withDiscount(how, money(r.discount));
  }

  String _method(Receipt r) {
    if (r.customer != null) return S.boughtOnDebt(r.customer!);
    return r.transfer ? S.paidTransfer : S.paidCash;
  }

  Future<void> _send(Receipt r) async {
    final text = receiptText(r, _method(r));
    var opened = false;
    try {
      opened = await launchUrl(
        shareLink(text),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      opened = false;
    }
    if (!opened && mounted) setState(() => _message = S.cannotOpen);
  }

  Future<void> _cancel(Receipt receipt) async {
    final yes = await confirm(
      context,
      title: S.cancelSaleTitle,
      text: S.cancelSaleText(money(receipt.total)),
      yes: S.cancelSale,
      no: S.keep,
    );
    if (!yes) return;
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
          Text(
            r.items.replaceAll('\n', ', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            children: [
              Expanded(child: Text(_how(r), style: hintStyle)),
              IconButton(
                tooltip: S.sendReceipt,
                onPressed: () => _send(r),
                icon: const Icon(AppIcons.share, size: iconS, color: C.blue),
              ),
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
