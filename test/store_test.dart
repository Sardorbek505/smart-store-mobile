import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_store_mobile/strings.dart';
import 'package:smart_store_mobile/data/search.dart';
import 'package:smart_store_mobile/data/receipt_text.dart';
import 'package:smart_store_mobile/data/contact.dart';
import 'package:smart_store_mobile/data/quick_cash.dart';
import 'package:smart_store_mobile/data/database.dart';
import 'package:smart_store_mobile/data/scan_gate.dart';
import 'package:smart_store_mobile/data/store.dart';
import 'package:smart_store_mobile/format.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final now = DateTime(2026, 12, 4, 12);

  Future<Store> demoStore() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(db.close);
    await createSchema(db);
    await seedDemo(db, now);
    final store = Store(db, clock: () => now);
    await store.reload();
    return store;
  }

  test('деньги выводятся с пробелами и тиынами', () {
    expect(money(123456700), '1 234 567 ₸');
    expect(money(1050), '10,50 ₸');
    expect(money(0), '0 ₸');
  });

  test('перевод Kaspi считается отдельно от наличных', () async {
    final store = await demoStore();
    final cash = store.report.cash;
    final transfer = store.report.transfer;
    final product = store.products.firstWhere((p) => p.stock > 0);

    store.changeQty(product, 1);
    final id = await store.checkout(transfer: true);

    expect(store.report.cash, cash);
    expect(store.report.transfer, transfer + product.price);
    expect(store.receipts.firstWhere((r) => r.id == id).transfer, isTrue);
    expect(store.report.average, store.report.revenue ~/ store.report.receipts);
  });

  test('база версии 2 с чеками обновляется без потерь', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(db.close);
    for (final sql in schema) {
      await db.execute(
        sql
            .replaceAll('is_transfer INTEGER NOT NULL DEFAULT 0,', '')
            .replaceAll('discount INTEGER NOT NULL DEFAULT 0,', ''),
      );
    }
    await db.insert('products', {
      'name': 'Бур',
      'barcode': '1',
      'price': 95000,
      'stock': 5,
    });
    await db.insert('sales', {
      'created_at': now.millisecondsSinceEpoch,
      'total': 95000,
      'is_debt': 0,
    });
    await db.insert('sale_items', {
      'sale_id': 1,
      'product_id': 1,
      'qty': 1,
      'price': 95000,
    });

    await upgradeSchema(db, 2);
    final store = Store(db, clock: () => now);
    await store.reload();

    expect(store.report.cash, 95000);
    expect(store.report.transfer, 0);
    store.changeQty(store.products.single, 1);
    await store.checkout(transfer: true);
    expect(store.report.transfer, 95000);
  });

  test(
    'в отправленном чеке название с запятой остаётся одной строкой',
    () async {
      final store = await demoStore();
      final grinder = store.products.firstWhere(
        (p) => p.name.contains(', 125'),
      );
      final other = store.products.firstWhere(
        (p) => p.stock > 0 && p.id != grinder.id,
      );
      store.changeQty(grinder, 1);
      store.changeQty(other, 1);
      final id = await store.checkout();

      final receipt = store.receipts.firstWhere((r) => r.id == id);
      final lines = receiptText(receipt, 'Наличные').split('\n');
      expect(lines, hasLength(5)); // шапка, две покупки, итог, оплата
      expect(lines, contains('${grinder.name} × 1'));
    },
  );

  test('со скидкой в чек и отчёт идёт то, что заплатили', () async {
    final store = await demoStore();
    final revenue = store.report.revenue;
    final product = store.products.firstWhere((p) => p.stock > 1);
    store.changeQty(product, 2);
    expect(store.setDiscount(50000), isTrue);
    final paid = product.price * 2 - 50000;
    expect(store.cartTotal, paid);

    final id = await store.checkout();

    final receipt = store.receipts.firstWhere((r) => r.id == id);
    expect(receipt.total, paid);
    expect(receipt.discount, 50000);
    expect(store.report.revenue, revenue + paid);
    expect(store.report.average, store.report.revenue ~/ store.report.receipts);
    expect(store.cartDiscount, 0);
    final text = receiptText(receipt, 'Наличные');
    expect(text, contains('Скидка: ${money(50000)}\nИтого: ${money(paid)}'));
  });

  test('скидка не бывает больше чека и не переходит в следующий', () async {
    final store = await demoStore();
    final product = store.products.firstWhere((p) => p.stock > 1);
    store.changeQty(product, 2);
    expect(store.setDiscount(product.price * 2), isFalse);
    expect(store.setDiscount(-1), isFalse);
    expect(store.setDiscount(product.price), isTrue);

    // Убрали одну штуку: чек сравнялся со скидкой, она снимается.
    store.changeQty(product, -1);
    expect(store.cartDiscount, 0);
    expect(store.cartTotal, product.price);

    expect(store.setDiscount(100), isTrue);
    store.setQty(product, 0);
    store.changeQty(product, 1);
    expect(store.cartDiscount, 0);
  });

  test('в долг со скидкой должен столько, сколько в чеке', () async {
    final store = await demoStore();
    final debtor = store.debtors.first;
    final product = store.products.firstWhere((p) => p.stock > 0);
    store.changeQty(product, 1);
    store.setDiscount(10000);
    await store.checkout(debtorId: debtor.id);
    final after = store.debtors.firstWhere((d) => d.id == debtor.id);
    expect(after.balance, debtor.balance + product.price - 10000);
  });

  test('база версии 3 получает скидку, старые чеки без неё', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(db.close);
    for (final sql in schema) {
      await db.execute(
        sql.replaceAll('discount INTEGER NOT NULL DEFAULT 0,', ''),
      );
    }
    await db.insert('products', {
      'name': 'Бур',
      'barcode': '1',
      'price': 95000,
      'stock': 5,
    });
    await db.insert('sales', {
      'created_at': now.millisecondsSinceEpoch,
      'total': 95000,
      'is_debt': 0,
      'is_transfer': 1,
    });
    await db.insert('sale_items', {
      'sale_id': 1,
      'product_id': 1,
      'qty': 1,
      'price': 95000,
    });

    await upgradeSchema(db, 3);
    final store = Store(db, clock: () => now);
    await store.reload();

    expect(store.receipts.single.discount, 0);
    expect(store.report.transfer, 95000);
  });

  test('версия в приложении та же, что в pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: $appVersion+'));
  });

  test('продажа уменьшает остаток и попадает в отчёт', () async {
    final store = await demoStore();
    final before = store.products.firstWhere((p) => p.stock > 1);
    final revenue = store.report.revenue;

    store.changeQty(before, 2);
    await store.checkout();

    final after = store.products.firstWhere((p) => p.id == before.id);
    expect(after.stock, before.stock - 2);
    expect(store.report.revenue, revenue + before.price * 2);
    expect(store.cart, isEmpty);
  });

  test('нельзя положить в корзину больше остатка', () async {
    final store = await demoStore();
    final empty = store.products.firstWhere((p) => p.stock == 0);
    expect(store.changeQty(empty, 1), isFalse);
  });

  test('оплата уменьшает долг, старый долг считается просроченным', () async {
    final store = await demoStore();
    final late = store.debtors.firstWhere((d) => d.isOverdue(now));

    await store.payDebt(late, 100000);

    final after = store.debtors.firstWhere((d) => d.id == late.id);
    expect(after.balance, late.balance - 100000);
    expect(() => store.payDebt(after, after.balance + 1), throwsArgumentError);
  });

  test('приход увеличивает остаток и меняет цену', () async {
    final store = await demoStore();
    final product = store.products.first;

    await store.updateProduct(product.id, price: 100000, received: 5);

    final after = store.products.firstWhere((p) => p.id == product.id);
    expect(after.stock, product.stock + 5);
    expect(after.price, 100000);
  });

  test('сброс возвращает демо-данные', () async {
    final store = await demoStore();
    final revenue = store.report.revenue;
    store.changeQty(store.products.firstWhere((p) => p.stock > 0), 1);
    await store.checkout();

    await store.resetDemo();

    expect(store.report.revenue, revenue);
    expect(store.products, hasLength(10));
    expect(store.cart, isEmpty);
  });

  test('отмена продажи возвращает товар и выручку', () async {
    final store = await demoStore();
    final product = store.products.firstWhere((p) => p.stock > 1);
    final revenue = store.report.revenue;
    final receipts = store.receipts.length;
    store.changeQty(product, 2);
    final id = await store.checkout();
    expect(store.receipts.first.id, id);

    await store.cancelSale(id);

    final after = store.products.firstWhere((p) => p.id == product.id);
    expect(after.stock, product.stock);
    expect(store.report.revenue, revenue);
    expect(store.receipts, hasLength(receipts));
    expect(store.cancelSale(id), throwsStateError);
  });

  test('нельзя отменить долг, по которому уже платили', () async {
    final store = await demoStore();
    // Арман: взял на 42 900, вернул 15 000.
    final sale = (await store.db.query(
      'sales',
      where: 'customer_id = 1',
    )).single;

    await expectLater(store.cancelSale(sale['id'] as int), throwsStateError);
    expect(store.debtors.firstWhere((d) => d.id == 1).balance, 2790000);
  });

  test('неоплаченный долг отменяется', () async {
    final store = await demoStore();
    final product = store.products.firstWhere((p) => p.stock > 0);
    final before = store.debtors.firstWhere((d) => d.id == 2).balance;
    store.changeQty(product, 1);
    final id = await store.checkout(debtorId: 2);

    await store.cancelSale(id);

    expect(store.debtors.firstWhere((d) => d.id == 2).balance, before);
  });

  test('ходовые товары есть на складе, самый частый первый', () async {
    final store = await demoStore();
    expect(store.popular, hasLength(4));
    expect(store.popular.first.name, startsWith('Диск отрезной'));
    expect(store.popular.every((p) => p.stock > 0), isTrue);
  });

  test('быстрые суммы: без сдачи и круглые выше чека', () {
    expect(quickCash(4290000), [42900, 43000, 45000, 50000]);
    expect(quickCash(35000), [350, 1000, 5000, 10000]);
    expect(quickCash(2000000), [20000, 21000, 25000, 30000]);
    expect(quickCash(1050).first, 11);
  });

  test('номер и ссылка WhatsApp', () {
    expect(phoneDigits('+7 701 000 11 22'), '77010001122');
    expect(phoneDigits('8 (701) 000-11-22'), '77010001122');
    expect(phoneDigits('701 000 11 22'), '77010001122');
    expect(callLink('+7 701 000 11 22').toString(), 'tel:+77010001122');
    expect(
      whatsappLink('87010001122', 'Долг: 5 ₸').toString(),
      startsWith('https://wa.me/77010001122?text=%D0%94'),
    );
  });

  test('товар переименовывается, а чужой штрихкод занять нельзя', () async {
    final store = await demoStore();
    final a = store.products[0];
    final b = store.products[1];

    await store.updateProduct(a.id, name: 'Новое имя', price: a.price);

    expect(store.products.any((p) => p.name == 'Новое имя'), isTrue);
    await expectLater(
      store.updateProduct(a.id, barcode: b.barcode, price: a.price),
      throwsA(anything),
    );
  });

  test('удалённый товар пропадает, а чек и штрихкод остаются целы', () async {
    final store = await demoStore();
    final product = store.products.firstWhere((p) => p.stock > 1);
    store.changeQty(product, 1);
    final id = await store.checkout();
    store.changeQty(store.products.firstWhere((p) => p.id == product.id), 1);

    await store.deleteProduct(product.id);

    expect(store.products.any((p) => p.id == product.id), isFalse);
    expect(store.popular.any((p) => p.id == product.id), isFalse);
    expect(store.cart, isEmpty);
    final receipt = store.receipts.firstWhere((r) => r.id == id);
    expect(receipt.items, contains(product.name));
    await store.addProduct('Замена', product.barcode, 100, 1);
    expect(store.findByBarcode(product.barcode)!.name, 'Замена');
  });

  test('база первой версии обновляется без потери товаров', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(db.close);
    await db.execute(
      'CREATE TABLE products(id INTEGER PRIMARY KEY, name TEXT, '
      'barcode TEXT UNIQUE, price INTEGER, stock INTEGER)',
    );
    await db.execute('CREATE TABLE sales(id INTEGER PRIMARY KEY)');
    await db.insert('products', {
      'name': 'Старый',
      'barcode': '1',
      'price': 100,
      'stock': 1,
    });

    await upgradeSchema(db, 1);

    final row = (await db.query('products', where: 'archived = 0')).single;
    expect(row['name'], 'Старый');
  });

  test('количество числом не больше остатка, 0 убирает', () async {
    final store = await demoStore();
    final product = store.products.firstWhere((p) => p.stock > 3);
    expect(store.setQty(product, product.stock), isTrue);
    expect(store.setQty(product, product.stock + 1), isFalse);
    expect(store.qtyInCart(product.id), product.stock);
    expect(store.setQty(product, 0), isTrue);
    expect(store.cart, isEmpty);
  });

  test('клиент правится, история складывается в остаток долга', () async {
    final store = await demoStore();
    await store.updateCustomer(1, 'Арман С.', '8 701 999 88 77');
    final arman = store.debtors.firstWhere((d) => d.id == 1);
    expect(arman.name, 'Арман С.');

    final history = await store.debtHistory(1);
    final balance = history.fold(
      0,
      (sum, e) => sum + (e.isPayment ? -e.amount : e.amount),
    );
    expect(balance, arman.balance);
    expect(history.first.isPayment, isTrue);
  });

  test('неделя: семь дней, сегодня совпадает с отчётом', () async {
    final store = await demoStore();
    expect(store.week, hasLength(7));
    expect(store.week.last.total, store.report.revenue);
    expect(store.week.where((d) => d.total > 0).length, greaterThan(4));
  });

  test('месяц: тридцать дней, неделя — его конец', () async {
    final store = await demoStore();
    expect(store.days, hasLength(historyDays));
    expect(store.week.first.day, store.days[historyDays - 7].day);
    final older = store.days.take(historyDays - 7);
    expect(older.where((d) => d.total > 0).length, greaterThan(10));
  });

  test('ползунок долга: круглые суммы, в конце ровно весь долг', () {
    expect(snapAmount(0, 86400), 0);
    expect(snapAmount(10240, 86400), 10000);
    expect(snapAmount(86300, 86400), 86400);
    expect(snapAmount(86400, 86400), 86400);
    expect(snapAmount(260, 1450), 300);
    expect(snapAmount(40, 40), 40);
  });

  test('поиск: слова в любом порядке, «ё» как «е»', () async {
    final store = await demoStore();
    List<String> find(String q) => [
      for (final p in store.products)
        if (matchesQuery(p, q)) p.name,
    ];
    expect(find('125 болгарка'), hasLength(1));
    expect(find('шуруповерт'), find('шуруповёрт'));
    expect(find('шуруповерт'), isNotEmpty);
    expect(find('такого нет'), isEmpty);
  });

  test('камера не добавляет один код дважды подряд', () {
    final gate = ScanGate();
    expect(gate.accept('1', now), isTrue);
    expect(gate.accept('1', now.add(const Duration(seconds: 1))), isFalse);
    expect(gate.accept('1', now.add(const Duration(seconds: 2))), isFalse);
    expect(gate.accept('2', now.add(const Duration(seconds: 2))), isTrue);
    expect(gate.accept('2', now.add(const Duration(seconds: 9))), isTrue);
  });
}
