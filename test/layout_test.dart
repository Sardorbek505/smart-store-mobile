import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_store_mobile/data/database.dart';
import 'package:smart_store_mobile/data/store.dart';
import 'package:smart_store_mobile/main.dart';
import 'package:smart_store_mobile/strings.dart';
import 'package:smart_store_mobile/theme.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Все экраны и шторки на маленьком телефоне с крупным шрифтом.
/// Любое «не влезло» (RenderFlex overflow) роняет тест.
void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    // Без этого тест меряет текст квадратным тестовым шрифтом.
    final font = FontLoader(fontName)
      ..addFont(rootBundle.load('assets/fonts/GolosText.ttf'));
    await font.load();
  });

  Future<Store> open(WidgetTester tester, double scale) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await tester.runAsync(() async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await createSchema(db);
      await seedDemo(db, DateTime.now());
      final store = Store(db);
      await store.reload();
      return store;
    });
    await tester.pumpWidget(SmartStoreApp(store: store!));
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Finder tab(IconData icon) => find.byIcon(icon).last;

  for (final scale in [1.0, 1.3]) {
    testWidgets('всё помещается, шрифт × $scale', (tester) async {
      final store = await open(tester, scale);

      // Товары: новый товар и правка существующего.
      await tap(tester, find.byTooltip(S.newProduct));
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.text(store.products.first.name));
      expect(find.text(S.editProduct), findsOneWidget);
      await tap(tester, find.byTooltip(S.cancel));

      // Продажа с тремя позициями и крупными суммами.
      for (final product in store.products.take(3)) {
        store.changeQty(product, 1);
      }
      await tester.pumpAndSettle();
      await tester.tap(tab(Icons.shopping_bag_outlined));
      await tester.pumpAndSettle();
      expect(find.text(S.slideToPay), findsOneWidget);
      await tap(tester, find.text(S.countChange));
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.text(S.onDebt));
      await tap(tester, find.text(S.chooseCustomer));
      await tap(tester, find.byTooltip(S.cancel));

      // Долги и приём оплаты.
      await tester.tap(tab(Icons.people_outline));
      await tester.pumpAndSettle();
      await tap(tester, find.text(store.debtors.first.name));
      await tap(tester, find.text(S.allSum));
      expect(find.text(S.takePayment), findsOneWidget);
      await tap(tester, find.byTooltip(S.cancel));

      // Отчёт до самого низа.
      await tester.tap(tab(Icons.bar_chart));
      await tester.pumpAndSettle();
      await tester.drag(find.text(S.topToday), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('кнопка «назад» с вкладки ведёт на товары', (tester) async {
    await open(tester, 1);
    await tester.tap(tab(Icons.bar_chart));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(S.search), findsOneWidget);
  });
}
