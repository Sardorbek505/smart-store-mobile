import 'package:flutter_test/flutter_test.dart';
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

  test('камера не добавляет один код дважды подряд', () {
    final gate = ScanGate();
    expect(gate.accept('1', now), isTrue);
    expect(gate.accept('1', now.add(const Duration(seconds: 1))), isFalse);
    expect(gate.accept('1', now.add(const Duration(seconds: 2))), isFalse);
    expect(gate.accept('2', now.add(const Duration(seconds: 2))), isTrue);
    expect(gate.accept('2', now.add(const Duration(seconds: 9))), isTrue);
  });
}
