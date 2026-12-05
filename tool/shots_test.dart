// Картинки экранов без эмулятора:
//   flutter test tool/shots_test.dart --update-goldens
// Результат в build/shots/*.png
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_store_mobile/data/database.dart';
import 'package:smart_store_mobile/data/store.dart';
import 'package:smart_store_mobile/main.dart';
import 'package:smart_store_mobile/strings.dart';
import 'package:smart_store_mobile/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:smart_store_mobile/icons.dart';

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    for (final family in ['Phosphor', 'PhosphorFill']) {
      final file = family == 'Phosphor' ? 'Phosphor' : 'Phosphor-Fill';
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
    await (FontLoader(
      fontName,
    )..addFont(rootBundle.load('assets/fonts/GolosText.ttf'))).load();
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ).readAsBytesSync();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
  });

  testWidgets('снимки', (tester) async {
    debugDisableShadows = false;
    tester.view.physicalSize = const Size(780, 1690);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 48);
    addTearDown(tester.view.reset);
    final store = (await tester.runAsync(() async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await createSchema(db);
      await seedDemo(db, DateTime.now());
      final store = Store(db);
      await store.reload();
      return store;
    }))!;
    await tester.pumpWidget(SmartStoreApp(store: store));
    await tester.pumpAndSettle();

    Future<void> shot(String name) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/shots/$name.png'),
    );
    Future<void> tap(Finder f) async {
      await tester.tap(f.hitTestable().first);
      await tester.pumpAndSettle();
    }

    Future<void> tab(IconData icon) => tap(
      find
          .byWidgetPredicate(
            (w) => w is Icon && w.icon?.codePoint == icon.codePoint,
          )
          .last,
    );
    Future<void> db() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
    }

    await tab(AppIcons.sale);
    await shot('01-empty');
    await tab(AppIcons.products);
    await tap(find.byTooltip(S.toCart));
    await tap(find.byTooltip(S.addOne));
    await shot('02-products');
    await tester.tap(find.byTooltip(S.toCart).hitTestable().first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    await shot('03-products-motion');
    await tester.pumpAndSettle();
    await tab(AppIcons.sale);
    await shot('04-cart');
    await tap(find.text(S.discount));
    await tap(find.text('5'));
    await tap(find.text('00'));
    await shot('04b-discount');
    await tap(find.text(S.applyDiscount));
    await shot('04c-discounted');
    await tap(find.text(S.countChange));
    await tap(find.text(S.exactCash));
    await shot('05-change');
    await tap(find.byTooltip(S.cancel));

    await tester.drag(find.text(S.slideToPay), const Offset(500, 0));
    await db();
    await tester.pump(const Duration(milliseconds: 500));
    await shot('06-printing');
    await tester.pump(const Duration(milliseconds: 900));
    await shot('07-receipt');
    await tester.pumpAndSettle();
    await shot('08-undo');
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();

    await tab(AppIcons.report);
    await shot('09-report');
    await tap(find.text(S.receiptsToday));
    await shot('10-receipts');
    await tap(find.byTooltip(S.cancel));
    await tab(AppIcons.debts);
    await tap(find.text(store.debtors.first.name));
    await shot('11-debt');
    await tester.tap(find.text(S.history));
    await db();
    await tester.pumpAndSettle();
    await shot('12-history');
    await tap(find.byTooltip(S.cancel).last);
    await tap(find.byTooltip(S.cancel));
    await tab(AppIcons.products);
    await tap(find.text(store.products.first.name));
    await shot('13-edit');
    await tap(find.byTooltip(S.cancel));
    await tap(find.byTooltip(S.toCart));
    await tap(find.byTooltip(S.qtyTitle));
    await shot('14-qty');
    await tap(find.text(S.cancel));
    await tab(AppIcons.report);
    await tester.drag(find.text(S.receiptsToday), const Offset(0, -330));
    await tester.pumpAndSettle();
    await shot('15-week');
    await tester.drag(find.text(S.receiptsToday), const Offset(0, 330));
    await tester.pumpAndSettle();
    await tap(find.byTooltip(S.about));
    await shot('16-about');
    await tap(find.byTooltip(S.cancel));
    await tab(AppIcons.debts);
    await shot('17-debts');
    await tab(AppIcons.products);
    await tester.enterText(find.byType(TextField).first, '4600000000000');
    await tester.pumpAndSettle();
    await shot('18-nothing');
    await tap(find.text(S.resetSearch));
    await tab(AppIcons.sale);
    if (find.text(S.transfer).evaluate().isEmpty) {
      await tab(AppIcons.products);
      await tap(find.byTooltip(S.toCart).first);
      await tester.pump(const Duration(seconds: 1));
      await tab(AppIcons.sale);
    }
    await tap(find.text(S.transfer));
    await shot('19-kaspi');
    await tab(AppIcons.report);
    await tap(find.text(S.receiptsToday));
    await shot('20-receipts');
    debugDisableShadows = true;
  });
}
