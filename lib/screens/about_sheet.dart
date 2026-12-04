import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Что это за приложение, где лежат данные и возврат учебного набора.
Future<void> showAboutSheet(BuildContext context, Store store) {
  return showAppSheet<void>(
    context,
    S.about,
    Builder(
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(S.version, style: itemStyle),
          const SizedBox(height: 4),
          const Text(S.aboutText, style: hintStyle),
          const SizedBox(height: 16),
          const Text(S.privacyTitle, style: itemStyle),
          const SizedBox(height: 4),
          const Text(S.privacyText, style: hintStyle),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () async {
              if (!await resetDemoData(sheet, store)) return;
              if (sheet.mounted) Navigator.pop(sheet);
              if (context.mounted) toast(context, S.resetDone);
            },
            child: const Text(S.demoData),
          ),
        ],
      ),
    ),
  );
}

/// Спрашивает и заменяет всё учебным набором. true — заменили.
Future<bool> resetDemoData(BuildContext context, Store store) async {
  final yes = await confirm(
    context,
    title: S.resetTitle,
    text: S.resetText,
    yes: S.reset,
  );
  if (yes) await store.resetDemo();
  return yes;
}
