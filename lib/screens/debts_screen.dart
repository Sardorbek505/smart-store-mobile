import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/contact.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../format.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/amount_slider.dart';
import '../widgets/common.dart';
import '../widgets/numpad.dart';
import 'debtor_sheets.dart';
import '../icons.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final now = store.now;
    final owing = [
      for (final d in store.debtors)
        if (d.balance > 0) d,
    ];
    // Кому пора напомнить — наверху, дальше по размеру долга.
    int late(Debtor d) => d.isOverdue(now) ? 1 : 0;
    owing.sort((a, b) {
      final byLate = late(b) - late(a);
      return byLate != 0 ? byLate : b.balance.compareTo(a.balance);
    });
    final total = owing.fold(0, (sum, d) => sum + d.balance);
    final overdue = owing.fold(0, (sum, d) => sum + late(d) * d.balance);
    return ScreenBody(
      children: [
        AppCard(
          color: C.blue,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.allDebts, style: hintStyle.copyWith(color: C.onBlueMuted)),
              BigAmount(money(total), rolling: total, color: Colors.white),
              if (overdue > 0)
                Text(
                  S.overdueTotal(money(overdue)),
                  style: itemStyle.copyWith(color: Colors.white),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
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
          Text(money(d.balance), style: priceStyle),
          const Icon(AppIcons.next, color: C.muted),
        ],
      ),
    );
  }

  Future<void> _openPayment(BuildContext context, Debtor d) {
    var amount = 0;
    var saving = false;
    var dragging = false;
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
              if (phoneDigits(d.phone).isNotEmpty) _contacts(context, d),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => showDebtHistory(context, store, d),
                    icon: const Icon(AppIcons.history, size: iconS),
                    label: const Text(S.history),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () {
                      // Шторка оплаты показывает старые данные — закрываем.
                      Navigator.pop(sheet);
                      showCustomerForm(context, store, d);
                    },
                    icon: const Icon(AppIcons.edit, size: iconS),
                    label: const Text(S.editCustomer),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AmountPad(
                roll: !dragging,
                below: AmountSlider(
                  tenge: amount,
                  max: d.balance ~/ 100,
                  onChanged: (value) => setState(() => amount = value),
                  onDragging: (value) => setState(() => dragging = value),
                ),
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: valid ? pay : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          valid
                              ? S.takeSum(money(amount * 100))
                              : S.takePayment,
                        ),
                      ),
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

  Widget _contacts(BuildContext context, Debtor d) {
    Future<void> open(Uri link) async {
      var opened = false;
      try {
        opened = await launchUrl(link, mode: LaunchMode.externalApplication);
      } on PlatformException {
        opened = false;
      }
      if (!opened && context.mounted) {
        Navigator.pop(context); // иначе сообщение спрячется за шторкой
        toast(context, S.cannotOpen);
      }
    }

    final text = S.reminder(money(d.balance));
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => open(callLink(d.phone)),
              icon: const Icon(AppIcons.call, size: iconS),
              label: const Text(S.call),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => open(whatsappLink(d.phone, text)),
              icon: const Icon(AppIcons.whatsapp, size: iconS),
              label: const Text(S.whatsapp),
            ),
          ),
        ],
      ),
    );
  }
}
