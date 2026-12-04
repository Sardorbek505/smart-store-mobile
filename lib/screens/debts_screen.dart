import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/numpad.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final owing = [
      for (final d in store.debtors)
        if (d.balance > 0) d,
    ];
    final total = owing.fold(0, (sum, d) => sum + d.balance);
    return ScreenBody(
      title: S.debts,
      children: [
        const Center(child: Text(S.allDebts, style: hintStyle)),
        BigAmount(money(total)),
        const SizedBox(height: 16),
        if (owing.isEmpty)
          const Center(child: Text(S.noDebts, style: hintStyle)),
        for (final debtor in owing)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _tile(context, debtor),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, Debtor d) {
    final late = d.isOverdue(store.now);
    return AppCard(
      onTap: () => _openPayment(context, d),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.name, style: itemStyle),
                const SizedBox(height: 4),
                Text(
                  late
                      ? S.overdue(d.daysOld(store.now))
                      : S.debtSince(shortDate(d.since!)),
                  style: hintStyle.copyWith(color: late ? C.amber : C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(money(d.balance), style: priceStyle.copyWith(fontSize: 16)),
          const Icon(Icons.chevron_right, color: C.muted),
        ],
      ),
    );
  }

  Future<void> _openPayment(BuildContext context, Debtor d) {
    var amount = 0;
    var saving = false;
    return showAppSheet<void>(
      context,
      d.name,
      StatefulBuilder(
        builder: (sheet, setState) {
          final valid = !saving && amount > 0 && amount * 100 <= d.balance;
          Future<void> pay() async {
            setState(() => saving = true);
            await store.payDebt(d, amount * 100);
            if (!sheet.mounted) return;
            Navigator.pop(sheet);
            if (context.mounted) toast(context, S.paymentDone);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${S.debtLine(money(d.balance))}\n${d.phone}'.trim(),
                textAlign: TextAlign.center,
                style: hintStyle,
              ),
              const SizedBox(height: 8),
              AmountPad(
                tenge: amount,
                // Красным: набрано больше, чем человек должен.
                tooMuch: amount * 100 > d.balance,
                onChanged: (value) => setState(() => amount = value),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () =>
                          setState(() => amount = d.balance ~/ 100),
                      child: const Text(S.allSum),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: valid ? pay : null,
                      child: const Text(S.takePayment),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
