import 'package:flutter_test/flutter_test.dart';
import 'package:smart_store_mobile/data/database.dart';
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
}
