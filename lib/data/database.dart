import 'package:sqflite/sqflite.dart';

const schema = [
  '''CREATE TABLE products(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    barcode TEXT NOT NULL UNIQUE,
    price INTEGER NOT NULL,
    stock INTEGER NOT NULL,
    archived INTEGER NOT NULL DEFAULT 0)''',
  '''CREATE TABLE customers(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    phone TEXT NOT NULL)''',
  '''CREATE TABLE sales(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    created_at INTEGER NOT NULL,
    total INTEGER NOT NULL,
    is_debt INTEGER NOT NULL,
    is_transfer INTEGER NOT NULL DEFAULT 0,
    discount INTEGER NOT NULL DEFAULT 0,
    customer_id INTEGER REFERENCES customers(id))''',
  '''CREATE TABLE sale_items(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    sale_id INTEGER NOT NULL REFERENCES sales(id),
    product_id INTEGER NOT NULL REFERENCES products(id),
    qty INTEGER NOT NULL,
    price INTEGER NOT NULL)''',
  '''CREATE TABLE debt_payments(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    customer_id INTEGER NOT NULL REFERENCES customers(id),
    created_at INTEGER NOT NULL,
    amount INTEGER NOT NULL)''',
];

Future<void> createSchema(Database db) async {
  for (final sql in schema) {
    await db.execute(sql);
  }
}

/// Версия 2: товар не стирается, а помечается удалённым,
/// чтобы старые чеки не потеряли названия.
/// Версия 3: у чека есть пометка «перевод Kaspi». Старые чеки — наличные.
/// Версия 4: скидка на чек. total — сколько заплатили, уже со скидкой.
const schemaVersion = 4;

Future<void> upgradeSchema(Database db, int from) async {
  if (from < 2) {
    await db.execute(
      'ALTER TABLE products ADD COLUMN archived INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (from < 3) {
    await db.execute(
      'ALTER TABLE sales ADD COLUMN is_transfer INTEGER NOT NULL DEFAULT 0',
    );
  }
  if (from < 4) {
    await db.execute(
      'ALTER TABLE sales ADD COLUMN discount INTEGER NOT NULL DEFAULT 0',
    );
  }
}

/// Демо-данные, чтобы приложение не открывалось пустым.
Future<void> seedDemo(DatabaseExecutor db, DateTime now) async {
  const products = [
    ('Дрель-шуруповёрт Makita DF333D', '4006381333931', 4290000, 7),
    ('Перфоратор Bosch GBH 2-26', '3165140344784', 7850000, 3),
    ('Болгарка DeWalt DWE4157, 125 мм', '5035048567214', 3180000, 5),
    ('Лобзик Total TS2081', '6925582100422', 1450000, 2),
    ('Набор бит, 32 предмета', '4607012345678', 420000, 24),
    ('Диск отрезной по металлу 125 мм', '4607012345685', 35000, 140),
    ('Бур SDS-plus 10×160 мм', '4607012345692', 95000, 36),
    ('Рулетка 5 м', '4607012345708', 120000, 0),
    ('Уровень строительный 60 см', '4607012345715', 260000, 11),
    ('Перчатки рабочие', '4607012345722', 25000, 85),
  ];
  for (final p in products) {
    await db.insert('products', {
      'name': p.$1,
      'barcode': p.$2,
      'price': p.$3,
      'stock': p.$4,
    });
  }

  Future<int> customer(String name, String phone) =>
      db.insert('customers', {'name': name, 'phone': phone});
  final arman = await customer('Арман Сеитов', '+7 701 000 11 22');
  final dina = await customer('Дина Ахметова', '+7 702 000 33 44');
  final ruslan = await customer('Руслан, стройбригада', '+7 705 000 55 66');

  final midnight = DateTime(now.year, now.month, now.day);
  var todaySales = 4; // чем раньше записан чек, тем он старше

  /// Время учебного чека: сегодняшние идут с разницей в 17 минут.
  DateTime when(int daysAgo) {
    if (daysAgo > 0) return now.subtract(Duration(days: daysAgo));
    final at = now.subtract(Duration(minutes: 17 * todaySales--));
    return at.isBefore(midnight) ? midnight : at;
  }

  Future<void> sale(
    int daysAgo,
    int productId,
    int qty, [
    int? debtor,
    bool transfer = false,
  ]) async {
    final price = products[productId - 1].$3;
    final at = when(daysAgo);
    final saleId = await db.insert('sales', {
      'created_at': at.millisecondsSinceEpoch,
      'total': price * qty,
      'is_debt': debtor == null ? 0 : 1,
      'is_transfer': transfer ? 1 : 0,
      'customer_id': debtor,
    });
    await db.insert('sale_items', {
      'sale_id': saleId,
      'product_id': productId,
      'qty': qty,
      'price': price,
    });
  }

  await sale(46, 2, 1, ruslan);
  await sale(12, 1, 1, arman);
  await sale(3, 9, 2, dina);
  // Прошлый месяц и неделя, чтобы в отчёте было что сравнить.
  // (дней назад, товар, сколько)
  const month = [
    (29, 2, 3), (27, 9, 2), (26, 5, 5), (24, 3, 4), (23, 1, 1), //
    (21, 6, 30), (20, 7, 8), (18, 2, 1), (17, 5, 2), (15, 9, 4), //
    (14, 3, 3), (13, 6, 25), (11, 1, 1), (10, 5, 6), (9, 7, 5), (8, 2, 2),
  ];
  for (final (ago, product, qty) in month) {
    await sale(ago, product, qty);
  }
  await sale(6, 5, 4);
  await sale(5, 3, 2);
  await sale(4, 1, 1);
  await sale(2, 2, 1);
  await sale(1, 9, 3);
  await sale(0, 3, 1);
  await sale(0, 6, 20);
  await sale(0, 5, 3, null, true);
  await sale(0, 7, 6, ruslan);
  await db.insert('debt_payments', {
    'customer_id': arman,
    'created_at': now.millisecondsSinceEpoch,
    'amount': 1500000,
  });
}
