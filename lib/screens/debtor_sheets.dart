import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Откуда взялся долг: покупки и оплаты по датам.
Future<void> showDebtHistory(BuildContext context, Store store, Debtor d) {
  final history = store.debtHistory(d.id);
  return showAppSheet<void>(
    context,
    d.name,
    FutureBuilder<List<DebtEntry>>(
      future: history,
      builder: (context, snapshot) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.debtLine(money(d.balance)), style: hintStyle),
          for (final entry in snapshot.data ?? const <DebtEntry>[])
            _HistoryRow(entry),
        ],
      ),
    ),
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow(this.entry);

  final DebtEntry entry;

  @override
  Widget build(BuildContext context) {
    final sign = entry.isPayment ? '−' : '+';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.items ?? S.payment, style: itemStyle),
                const SizedBox(height: 4),
                Text(shortDate(entry.at), style: hintStyle),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$sign${money(entry.amount)}',
            style: itemStyle.copyWith(color: entry.isPayment ? C.green : C.ink),
          ),
        ],
      ),
    );
  }
}

/// Исправить имя или номер: с ошибкой в номере WhatsApp не откроется.
Future<void> showCustomerForm(BuildContext context, Store store, Debtor d) {
  return showAppSheet<void>(
    context,
    S.customerData,
    _CustomerForm(store: store, debtor: d),
  );
}

class _CustomerForm extends StatefulWidget {
  const _CustomerForm({required this.store, required this.debtor});

  final Store store;
  final Debtor debtor;

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  late final _name = TextEditingController(text: widget.debtor.name);
  late final _phone = TextEditingController(text: widget.debtor.phone);
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = S.needName);
      return;
    }
    _saving = true;
    await widget.store.updateCustomer(
      widget.debtor.id,
      _name.text,
      _phone.text,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: S.customerName),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: S.phone),
        ),
        const SizedBox(height: 10),
        ErrorText(_error),
        FilledButton(onPressed: _save, child: const Text(S.save)),
      ],
    );
  }
}
