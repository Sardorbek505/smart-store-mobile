import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_store_mobile/data/database.dart';
import 'package:smart_store_mobile/data/store.dart';
import 'package:smart_store_mobile/format.dart';
import 'package:smart_store_mobile/main.dart';
import 'package:smart_store_mobile/strings.dart';
import 'package:smart_store_mobile/theme.dart';
import 'package:smart_store_mobile/widgets/motion.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:smart_store_mobile/icons.dart';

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

  // Открытая вкладка рисуется залитым значком с тем же кодом.
  Finder tab(IconData icon) => find
      .byWidgetPredicate(
        (w) => w is Icon && w.icon?.codePoint == icon.codePoint,
      )
      .last;

  /// Крутящееся число с этой суммой: по знакам его текстом не найти.
  Finder rolled(int tiyn) => find.byWidgetPredicate(
    (w) => w is RollingNumber && w.text == money(tiyn),
  );

  for (final scale in [1.0, 1.3]) {
    testWidgets('всё помещается, шрифт × $scale', (tester) async {
      final store = await open(tester, scale);

      // Товары: новый товар и правка существующего.
      await tap(tester, find.byTooltip(S.newProduct));
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.text(store.products.first.name));
      expect(find.text(S.editProduct), findsOneWidget);
      await tap(tester, find.byTooltip(S.cancel));

      // Крестик в поиске.
      await tester.drag(find.byType(ListView).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'бур');
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip(S.clear));
      expect(find.byTooltip(S.clear), findsNothing);

      // Счётчик на карточке и фильтр склада.
      await tap(tester, find.byTooltip(S.toCart));
      expect(find.byTooltip(S.removeOne), findsOneWidget);
      await tap(tester, find.byTooltip(S.addOne));
      expect(store.cartCount, 2);
      // Количество числом: сначала слишком много, потом можно.
      await tap(tester, find.byTooltip(S.qtyTitle));
      await tester.enterText(find.byType(TextField).last, '9999');
      await tap(tester, find.text(S.done));
      expect(find.text(S.done), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '2');
      await tap(tester, find.text(S.done));
      expect(find.text(S.done), findsNothing);
      expect(store.cartCount, 2);
      await tap(tester, find.byTooltip(S.removeOne));
      await tap(tester, find.byTooltip(S.removeOne));
      // Список прокрутился к кнопке — возвращаемся к фильтрам.
      await tester.drag(find.byType(ListView).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      await tap(tester, find.text(S.filterOut));
      expect(find.text('Рулетка 5 м'), findsOneWidget);
      await tap(tester, find.text(S.filterLow));
      expect(find.text('Рулетка 5 м'), findsNothing);
      await tap(tester, find.text(S.filterAll));

      // Пустая продажа: ходовые товары.
      await tester.tap(tab(AppIcons.sale));
      await tester.pumpAndSettle();
      expect(find.text(S.popular), findsOneWidget);
      await tap(tester, find.text(store.popular.first.name).hitTestable());
      expect(find.text(S.slideToPay), findsOneWidget);
      store.changeQty(store.popular.first, -1);
      await tester.pumpAndSettle();
      await tester.tap(tab(AppIcons.products));
      await tester.pumpAndSettle();

      // Продажа с тремя позициями и крупными суммами.
      for (final product in store.products.take(3)) {
        store.changeQty(product, 1);
      }
      await tester.pumpAndSettle();
      await tester.tap(tab(AppIcons.sale));
      await tester.pumpAndSettle();
      expect(find.text(S.slideToPay), findsOneWidget);
      // Скидка: сначала слишком большая, потом обычная.
      await tap(tester, find.text(S.discount));
      for (final key in ['9', '9', '9', '9', '9', '00']) {
        await tap(tester, find.text(key).last);
      }
      expect(find.text(S.tooBigDiscount), findsOneWidget);
      for (var i = 0; i < 7; i++) {
        await tap(tester, find.byIcon(AppIcons.backspace));
      }
      for (final key in ['2', '0', '0', '0', '0']) {
        await tap(tester, find.text(key).last);
      }
      await tap(tester, find.text(S.applyDiscount));
      expect(store.cartDiscount, 2000000);
      expect(
        find.text('${S.discount} ${S.minus(money(2000000))}'),
        findsOneWidget,
      );
      // Сдача считается от суммы со скидкой.
      await tap(tester, find.text(S.countChange));
      expect(
        find.text('${S.total}: ${money(store.cartSubtotal - 2000000)}'),
        findsOneWidget,
      );
      await tap(tester, find.text(S.exactCash));
      expect(find.textContaining('${S.change}: 0'), findsOneWidget);
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.text(S.onDebt));
      await tap(tester, find.text(S.chooseCustomer));
      await tap(tester, find.byTooltip(S.cancel));

      // Долги и приём оплаты.
      await tester.tap(tab(AppIcons.debts));
      await tester.pumpAndSettle();
      await tap(tester, find.text(store.debtors.first.name));
      expect(find.text(S.whatsapp), findsOneWidget);
      await tester.ensureVisible(find.text(S.history));
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.history));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('+'), findsWidgets);
      await tap(tester, find.byTooltip(S.cancel).last);
      await tap(tester, find.text(S.editCustomer));
      expect(find.text(S.customerData), findsOneWidget);
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.text(store.debtors.first.name));
      await tap(tester, find.text(S.allSum));
      expect(
        find.text(S.takeSum(money(store.debtors.first.balance))),
        findsOneWidget,
      );
      await tap(tester, find.byTooltip(S.cancel));

      // Отчёт до самого низа.
      await tester.tap(tab(AppIcons.report));
      await tester.pumpAndSettle();
      await tap(tester, find.text(S.receiptsToday));
      expect(find.text(S.undo), findsWidgets);
      await tap(tester, find.text(S.undo));
      expect(find.text(S.cancelSaleTitle), findsOneWidget);
      await tap(tester, find.text(S.keep));
      await tap(tester, find.byTooltip(S.cancel));
      await tap(tester, find.byKey(const ValueKey('bar3')));
      await tester.drag(
        find.byKey(const ValueKey('bar3')),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('свайп проводит продажу, чек выезжает и уходит сам', (
    tester,
  ) async {
    final store = await open(tester, 1.3);
    final before = store.receipts.length;
    for (final p in store.products.where((p) => p.stock > 0).take(6)) {
      store.changeQty(p, 1);
    }
    await tester.tap(tab(AppIcons.sale));
    await tester.pumpAndSettle();

    await tester.drag(find.text(S.slideToPay), const Offset(400, 0));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text(S.andMore(2)), findsOneWidget);
    // Пока чек на экране, кнопки отмены под ним нет.
    expect(find.text(S.undo), findsNothing);
    await tester.pumpAndSettle();

    expect(find.text(S.andMore(2)), findsNothing);
    expect(store.receipts, hasLength(before + 1));

    await tap(tester, find.text(S.undo));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(store.receipts, hasLength(before));
    expect(tester.takeException(), isNull);
  });

  testWidgets('цифры крутятся и останавливаются на новой сумме', (
    tester,
  ) async {
    final store = await open(tester, 1);
    final product = store.products.firstWhere((p) => p.stock > 2);
    store.changeQty(product, 1);
    await tester.tap(tab(AppIcons.sale));
    await tester.pumpAndSettle();

    store.changeQty(product, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    final shown = find.byWidgetPredicate(
      (w) => w is RollingNumber && w.text == money(product.price * 2),
    );
    expect(shown, findsOneWidget);
    // Старые цифры уехали: в числе по одному знаку на разряд.
    expect(
      find.descendant(of: shown, matching: find.byType(Text)),
      findsNWidgets(money(product.price * 2).length),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('подложка вкладки встаёт под свою кнопку', (tester) async {
    await open(tester, 1);
    for (final icon in [
      AppIcons.report,
      AppIcons.sale,
      AppIcons.debts,
      AppIcons.products,
    ]) {
      await tester.tap(tab(icon));
      await tester.pumpAndSettle();
      final marker = tester.getRect(find.byKey(const Key('tabMarker')));
      expect(marker.center.dx, closeTo(tester.getCenter(tab(icon)).dx, 1));
    }
  });

  testWidgets('товар летит в корзину, значок считает после посадки', (
    tester,
  ) async {
    final store = await open(tester, 1);
    final badge = find.descendant(
      of: find.byType(Badge),
      matching: find.text('1'),
    );

    await tester.tap(find.byTooltip(S.toCart).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(store.cartCount, 1);
    expect(find.byKey(const Key('flight')), findsOneWidget);
    expect(badge, findsNothing);

    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flight')), findsNothing);
    expect(badge, findsOneWidget);

    // «+» на уже добавленном товаре не запускает полёт.
    await tester.tap(find.byTooltip(S.addOne));
    await tester.pump();
    expect(find.byKey(const Key('flight')), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('график переключается на месяц, день выбирается пальцем', (
    tester,
  ) async {
    final store = await open(tester, 1.3);
    await tester.tap(tab(AppIcons.report));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('chart')),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tap(tester, find.text(S.days30));

    final sum = store.days.fold(0, (sum, d) => sum + d.total);
    expect(find.text(S.periodTotal(money(sum))), findsOneWidget);
    expect(find.byKey(const ValueKey('bar3')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('chart')));
    await tester.pumpAndSettle();
    final chart = tester.getRect(find.byKey(const Key('chart')));
    await tester.tapAt(chart.centerLeft + const Offset(2, 0));
    await tester.pumpAndSettle();
    final first = store.days.first;
    expect(find.text('${shortDate(first.day)}: '), findsOneWidget);
    expect(rolled(first.total), findsOneWidget);

    await tap(tester, find.text(S.days7));
    expect(find.byKey(const ValueKey('bar3')), findsOneWidget);

    // В неделе палец тоже ведёт по дням: от правого края к левому.
    final week = tester.getRect(find.byKey(const Key('chart')));
    final finger = await tester.startGesture(
      week.centerRight - const Offset(4, 0),
    );
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(Offset(-(week.width - 6) / 20, 0));
      await tester.pump();
    }
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('${shortDate(store.week.first.day)}: '), findsOneWidget);
    expect(rolled(store.week.first.total), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'потянули список вниз — открылся поиск',
    (tester) async {
      await open(tester, 1);
      bool searching() => tester
          .widget<EditableText>(find.byType(EditableText).first)
          .focusNode
          .hasFocus;
      final list = find.byType(ListView).first;

      // Чуть-чуть потянули: поиск не открывается.
      await tester.drag(list, const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(searching(), isFalse);

      final finger = await tester.startGesture(tester.getCenter(list));
      for (var i = 0; i < 12; i++) {
        await finger.moveBy(const Offset(0, 25));
        await tester.pump();
      }
      expect(find.byKey(const Key('pullIcon')), findsOneWidget);
      await finger.up();
      await tester.pumpAndSettle();
      expect(searching(), isTrue);
      expect(find.byKey(const Key('pullIcon')), findsNothing);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'прокрутка снизу до верха поиск не открывает',
    (tester) async {
      await open(tester, 1);
      final list = find.byType(ListView).first;
      await tester.drag(list, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.drag(list, const Offset(0, 900));
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(field.focusNode.hasFocus, isFalse);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('ползунок набирает долг, лишнее с клавиатуры не роняет', (
    tester,
  ) async {
    final store = await open(tester, 1.3);
    final debtor = store.debtors.firstWhere((d) => d.balance > 0);
    await tester.tap(tab(AppIcons.debts));
    await tester.pumpAndSettle();
    await tap(tester, find.text(debtor.name));

    await tester.ensureVisible(find.byType(Slider));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider), const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(rolled(debtor.balance), findsOneWidget);

    // Ещё два нуля: больше долга. Ползунок остаётся в конце.
    await tap(tester, find.text('00'));
    expect(
      tester.widget<Slider>(find.byType(Slider)).value,
      debtor.balance / 100,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('строку корзины смахнули и вернули', (tester) async {
    final store = await open(tester, 1.3);
    final product = store.products.firstWhere((p) => p.stock > 2);
    store.changeQty(product, 3);
    await tester.tap(tab(AppIcons.sale));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Dismissible), const Offset(-340, 0));
    await tester.pumpAndSettle();
    expect(store.cartCount, 0);
    expect(find.text(S.removedFromCart), findsOneWidget);

    await tester.tap(find.text(S.undo));
    await tester.pumpAndSettle();
    expect(store.qtyInCart(product.id), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('удалённый товар уезжает из списка', (tester) async {
    final store = await open(tester, 1.3);
    final product = store.products.first;
    await tap(tester, find.text(product.name));
    await tap(tester, find.text(S.deleteProduct));
    await tester.tap(find.text(S.delete).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Шторка закрывается, а товар ещё в списке: он только начинает уезжать.
    expect(store.products.any((p) => p.id == product.id), isTrue);

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
    }
    await tester.pumpAndSettle();
    expect(store.products.any((p) => p.id == product.id), isFalse);
    expect(find.text(product.name), findsNothing);
    expect(find.text(S.productDeleted), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('пустой поиск предлагает выход, «О приложении» открывается', (
    tester,
  ) async {
    await open(tester, 1.3);
    await tester.enterText(find.byType(TextField).first, '4600000000000');
    await tester.pumpAndSettle();
    expect(find.text(S.addThisCode), findsOneWidget);
    await tap(tester, find.text(S.resetSearch));
    expect(find.text(S.nothingFound), findsNothing);

    await tester.tap(tab(AppIcons.report));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip(S.about));
    expect(find.text(S.privacyText), findsOneWidget);
    await tap(tester, find.text(S.demoData));
    expect(find.text(S.resetTitle), findsOneWidget);
    await tap(tester, find.text(S.cancel));
    expect(tester.takeException(), isNull);
  });

  testWidgets('заставка уходит сама и пропускается касанием', (tester) async {
    final store = await open(tester, 1);
    final intro = find.byKey(const Key('intro'));
    expect(intro, findsNothing);

    await tester.pumpWidget(SmartStoreApp(key: UniqueKey(), store: store));
    await tester.pump(const Duration(milliseconds: 500));
    expect(intro, findsOneWidget);
    await tester.tap(intro);
    await tester.pump();
    expect(intro, findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('кнопка «назад» с вкладки ведёт на товары', (tester) async {
    await open(tester, 1);
    await tester.tap(tab(AppIcons.report));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text(S.search), findsOneWidget);
  });
}
