import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/quick_cash.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/numpad.dart';

/// Шторка «сколько дал покупатель» — считает сдачу.
Future<void> showChangeSheet(BuildContext context, int total) {
  var received = 0;
  return showAppSheet<void>(
    context,
    S.receivedMoney,
    StatefulBuilder(
      builder: (context, setState) {
        final diff = received * 100 - total;
        return Column(
          children: [
            Text('${S.total}: ${money(total)}', style: hintStyle),
            const SizedBox(height: 8),
            _QuickCash(
              total: total,
              onPick: (sum) => setState(() => received = sum),
            ),
            const SizedBox(height: 8),
            AmountPad(
              tenge: received,
              onChanged: (value) => setState(() => received = value),
            ),
            const SizedBox(height: 8),
            if (received == 0)
              const Text(S.enterReceived, style: hintStyle)
            else
              Text(
                diff >= 0
                    ? '${S.change}: ${money(diff)}'
                    : '${S.notEnough}: ${money(-diff)}',
                style: headStyle.copyWith(color: diff >= 0 ? C.green : C.amber),
              ),
          ],
        );
      },
    ),
  );
}

/// Сумма одним касанием: без сдачи или круглой купюрой.
class _QuickCash extends StatelessWidget {
  const _QuickCash({required this.total, required this.onPick});

  final int total;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        children: [
          for (final (i, sum) in quickCash(total).indexed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ActionChip(
                label: Text(i == 0 ? S.exactCash : groupDigits(sum)),
                shape: const StadiumBorder(),
                side: BorderSide.none,
                backgroundColor: C.blueSoft,
                labelStyle: const TextStyle(
                  fontFamily: fontName,
                  fontWeight: FontWeight.w600,
                  color: C.blue,
                ),
                onPressed: () => onPick(sum),
              ),
            ),
        ],
      ),
    );
  }
}

/// Выбор клиента для продажи в долг. Возвращает null, если закрыли.
Future<Debtor?> pickCustomer(BuildContext context, Store store) {
  return showAppSheet<Debtor>(
    context,
    S.chooseCustomer,
    _CustomerPicker(store: store),
  );
}

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker({required this.store});

  final Store store;

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = S.needName);
      return;
    }
    _saving = true;
    final id = await widget.store.addCustomer(_name.text, _phone.text);
    if (!mounted) return;
    Navigator.pop(context, widget.store.debtors.firstWhere((d) => d.id == id));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in widget.store.debtors)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(d.name, style: itemStyle),
            subtitle: Text(d.phone, style: hintStyle),
            trailing: d.balance > 0 ? Text(money(d.balance)) : null,
            onTap: () => Navigator.pop(context, d),
          ),
        const SizedBox(height: 12),
        const Text(S.newCustomer, style: itemStyle),
        const SizedBox(height: 8),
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
        FilledButton(onPressed: _create, child: const Text(S.save)),
      ],
    );
  }
}
