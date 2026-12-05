import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../strings.dart';
import 'database.dart';
import 'models.dart';

/// Вся работа с данными. После любой записи перечитываем базу
/// и вызываем notifyListeners() — экраны перерисовываются сами.
const historyDays = 30;

class Store extends ChangeNotifier {
  Store(this.db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final Database db;
  final DateTime Function() _now;

  List<Product> products = [];
  List<Debtor> debtors = [];
  DayReport report = const DayReport();
  List<Product> popular = []; // что берут чаще всего
  List<Receipt> receipts = []; // сегодняшние чеки, новые сверху
  List<DayTotal> days = []; // выручка по дням, последний — сегодня

  /// Последние семь дней.
  List<DayTotal> get week =>
      days.length > 7 ? days.sublist(days.length - 7) : days;
  final Map<int, int> _cart = {}; // id товара -> количество
  int _discount = 0; // скидка на текущий чек, тиыны

  static Future<Store> open() async {
    final path = p.join(await getDatabasesPath(), 'smart_store.db');
    final db = await openDatabase(
      path,
      version: schemaVersion,
      onUpgrade: (db, from, _) => upgradeSchema(db, from),
      onCreate: (db, _) async {
        await createSchema(db);
        await seedDemo(db, DateTime.now());
      },
    );
    final store = Store(db);
    await store.reload();
    return store;
  }

  DateTime get now => _now();

  Future<void> reload() async {
    products = (await db.query(
      'products',
      where: 'archived = 0',
      orderBy: 'name',
    )).map(Product.fromRow).toList();
    debtors = await _loadDebtors();
    report = await _loadReport();
    popular = await _loadPopular();
    receipts = await _loadReceipts();
    days = await _loadDays();
    _dropStaleDiscount();
    notifyListeners();
  }

  Product? findByBarcode(String code) {
    for (final product in products) {
      if (product.barcode == code.trim()) return product;
    }
    return null;
  }

  // ---------- Корзина ----------

  List<CartLine> get cart => [
    for (final product in products)
      if (_cart.containsKey(product.id)) CartLine(product, _cart[product.id]!),
  ];

  /// Сумма по ценам, без скидки.
  int get cartSubtotal => cart.fold(0, (sum, line) => sum + line.total);

  int get cartDiscount => _discount;

  /// Сколько платит покупатель.
  int get cartTotal => cartSubtotal - _discount;

  /// Скидка меньше суммы чека: даром товар не отдаём. 0 убирает её.
  bool setDiscount(int amount) {
    if (amount < 0 || (amount > 0 && amount >= cartSubtotal)) return false;
    _discount = amount;
    notifyListeners();
    return true;
  }

  /// Чек подешевел до скидки или опустел — старая скидка не годится.
  void _dropStaleDiscount() {
    if (_discount >= cartSubtotal) _discount = 0;
  }

  int get cartCount => _cart.values.fold(0, (sum, qty) => sum + qty);

  int qtyInCart(int productId) => _cart[productId] ?? 0;

  /// Задаёт количество числом. 0 убирает товар из корзины.
  bool setQty(Product product, int qty) =>
      changeQty(product, qty - qtyInCart(product.id));

  /// Меняет количество в корзине. Больше остатка положить нельзя.
  bool changeQty(Product product, int delta) {
    final next = (_cart[product.id] ?? 0) + delta;
    if (next > product.stock) return false;
    if (next <= 0) {
      _cart.remove(product.id);
    } else {
      _cart[product.id] = next;
    }
    _dropStaleDiscount();
    notifyListeners();
    return true;
  }

  // ---------- Запись в базу ----------

  Future<void> addProduct(
    String name,
    String barcode,
    int price,
    int stock,
  ) async {
    await db.insert('products', {
      'name': name.trim(),
      'barcode': barcode.trim(),
      'price': price,
      'stock': stock,
    });
    await reload();
  }

  /// Исправляет товар и принимает приход на склад.
  Future<void> updateProduct(
    int id, {
    String? name,
    String? barcode,
    required int price,
    int received = 0,
  }) async {
    if (price <= 0 || received < 0) throw ArgumentError(S.badPrice);
    if (name?.trim() == '' || barcode?.trim() == '') {
      throw ArgumentError(S.fillAll);
    }
    await db.rawUpdate(
      'UPDATE products SET name = IFNULL(?, name), '
      'barcode = IFNULL(?, barcode), price = ?, stock = stock + ? '
      'WHERE id = ?',
      [name?.trim(), barcode?.trim(), price, received, id],
    );
    await reload();
  }

  /// Убирает товар из списка. Строка остаётся ради старых чеков,
  /// а штрихкод освобождается для нового товара.
  Future<void> deleteProduct(int id) async {
    await db.rawUpdate(
      "UPDATE products SET archived = 1, barcode = barcode || '#' || id "
      'WHERE id = ? AND archived = 0',
      [id],
    );
    _cart.remove(id);
    await reload();
  }

  Future<void> updateCustomer(int id, String name, String phone) async {
    if (name.trim().isEmpty) throw ArgumentError(S.needName);
    await db.update(
      'customers',
      {'name': name.trim(), 'phone': phone.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
    await reload();
  }

  /// Что человек брал в долг и когда платил. Новое сверху.
  Future<List<DebtEntry>> debtHistory(int customerId) async {
    final rows = await db.rawQuery(
      '''
      SELECT s.created_at AS at, s.total AS amount,
        GROUP_CONCAT(p.name || ' × ' || i.qty, ', ') AS items
      FROM sales s
      JOIN sale_items i ON i.sale_id = s.id
      JOIN products p ON p.id = i.product_id
      WHERE s.customer_id = ? AND s.is_debt = 1
      GROUP BY s.id
      UNION ALL
      SELECT created_at, amount, NULL FROM debt_payments
      WHERE customer_id = ?
      ORDER BY at DESC''',
      [customerId, customerId],
    );
    return [
      for (final row in rows)
        DebtEntry(
          DateTime.fromMillisecondsSinceEpoch(row['at'] as int),
          row['amount'] as int,
          row['items'] as String?,
        ),
    ];
  }

  /// Стирает всё и заново кладёт демо-данные с сегодняшними датами.
  Future<void> resetDemo() async {
    await db.transaction((txn) async {
      for (final table in [
        'sale_items',
        'sales',
        'debt_payments',
        'customers',
        'products',
      ]) {
        await txn.delete(table);
      }
      await txn.delete('sqlite_sequence'); // номера снова с 1
      await seedDemo(txn, now);
    });
    _cart.clear();
    _discount = 0;
    await reload();
  }

  Future<int> addCustomer(String name, String phone) async {
    final id = await db.insert('customers', {
      'name': name.trim(),
      'phone': phone.trim(),
    });
    await reload();
    return id;
  }

  /// Продажа — одна транзакция: или сохранится всё, или ничего.
  /// [debtorId] задан — продажа в долг, [transfer] — перевод Kaspi,
  /// иначе наличные. Возвращает номер чека.
  Future<int> checkout({int? debtorId, bool transfer = false}) async {
    final lines = cart;
    if (lines.isEmpty) throw StateError(S.emptyCart);
    final total = cartTotal;
    final discount = cartDiscount;
    final id = await db.transaction((txn) async {
      final saleId = await txn.insert('sales', {
        'created_at': now.millisecondsSinceEpoch,
        'total': total,
        'is_debt': debtorId == null ? 0 : 1,
        'is_transfer': transfer && debtorId == null ? 1 : 0,
        'discount': discount,
        'customer_id': debtorId,
      });
      for (final line in lines) {
        final changed = await txn.rawUpdate(
          'UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?',
          [line.qty, line.product.id, line.qty],
        );
        if (changed == 0) {
          throw StateError(S.shortStock(line.product.name));
        }
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': line.product.id,
          'qty': line.qty,
          'price': line.product.price,
        });
      }
      return saleId;
    });
    _cart.clear();
    _discount = 0;
    await reload();
    return id;
  }

  /// Отмена ошибочной продажи: товар возвращается на склад, чек удаляется.
  /// Всё в одной транзакции.
  Future<void> cancelSale(int saleId) async {
    await db.transaction((txn) async {
      final rows = await txn.query(
        'sales',
        where: 'id = ?',
        whereArgs: [saleId],
      );
      if (rows.isEmpty) throw StateError(S.saleGone);
      final sale = rows.first;
      if (sale['is_debt'] == 1) {
        // Иначе клиент окажется «в минусе»: заплатил за отменённую покупку.
        final customer = sale['customer_id'];
        final owed = Sqflite.firstIntValue(
          await txn.rawQuery(
            '''
            SELECT
              (SELECT IFNULL(SUM(total), 0) FROM sales
                WHERE customer_id = ? AND is_debt = 1) -
              (SELECT IFNULL(SUM(amount), 0) FROM debt_payments
                WHERE customer_id = ?)''',
            [customer, customer],
          ),
        )!;
        if ((sale['total'] as int) > owed) throw StateError(S.saleHasPayments);
      }
      final items = await txn.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );
      for (final item in items) {
        await txn.rawUpdate(
          'UPDATE products SET stock = stock + ? WHERE id = ?',
          [item['qty'], item['product_id']],
        );
      }
      await txn.delete('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
      await txn.delete('sales', where: 'id = ?', whereArgs: [saleId]);
    });
    await reload();
  }

  Future<void> payDebt(Debtor debtor, int amount) async {
    if (amount <= 0 || amount > debtor.balance) {
      throw ArgumentError(S.badAmount);
    }
    await db.insert('debt_payments', {
      'customer_id': debtor.id,
      'created_at': now.millisecondsSinceEpoch,
      'amount': amount,
    });
    await reload();
  }

  // ---------- Чтение ----------

  Future<List<Debtor>> _loadDebtors() async {
    final result = <Debtor>[];
    for (final row in await db.query('customers', orderBy: 'name')) {
      final id = row['id'] as int;
      final saleRows = await db.query(
        'sales',
        where: 'customer_id = ? AND is_debt = 1',
        whereArgs: [id],
        orderBy: 'created_at',
      );
      final sales = [
        for (final s in saleRows)
          DebtSale(
            DateTime.fromMillisecondsSinceEpoch(s['created_at'] as int),
            s['total'] as int,
          ),
      ];
      final paid = await _sum(
        'SELECT SUM(amount) FROM debt_payments WHERE customer_id = ?',
        [id],
      );
      final taken = sales.fold(0, (sum, s) => sum + s.total);
      result.add(
        Debtor(
          id: id,
          name: row['name'] as String,
          phone: row['phone'] as String,
          balance: taken - paid,
          since: oldestUnpaid(sales, paid),
        ),
      );
    }
    result.sort((a, b) => b.balance.compareTo(a.balance));
    return result;
  }

  /// Начало сегодняшнего дня.
  int get _today =>
      DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;

  /// Четыре самых ходовых товара из тех, что есть на складе.
  Future<List<Product>> _loadPopular() async {
    final rows = await db.rawQuery('''
      SELECT p.* FROM products p
      JOIN sale_items i ON i.product_id = p.id
      WHERE p.stock > 0 AND p.archived = 0
      GROUP BY p.id ORDER BY SUM(i.qty) DESC, p.name LIMIT 4''');
    return rows.map(Product.fromRow).toList();
  }

  Future<List<Receipt>> _loadReceipts() async {
    final rows = await db.rawQuery(
      '''
      SELECT s.id, s.created_at, s.total, s.is_transfer, s.discount,
        c.name AS customer,
        GROUP_CONCAT(p.name || ' × ' || i.qty, char(10)) AS items
      FROM sales s
      JOIN sale_items i ON i.sale_id = s.id
      JOIN products p ON p.id = i.product_id
      LEFT JOIN customers c ON c.id = s.customer_id
      WHERE s.created_at >= ?
      GROUP BY s.id ORDER BY s.created_at DESC, s.id DESC''',
      [_today],
    );
    return [
      for (final row in rows)
        Receipt(
          id: row['id'] as int,
          at: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
          total: row['total'] as int,
          items: row['items'] as String,
          customer: row['customer'] as String?,
          transfer: row['is_transfer'] == 1,
          discount: row['discount'] as int,
        ),
    ];
  }

  /// Выручка по дням за [historyDays] дней, последний — сегодня.
  /// Один запрос, а по дням чеки раскладываем уже в коде.
  Future<List<DayTotal>> _loadDays() async {
    final dates = [
      for (var ago = historyDays - 1; ago >= 0; ago--)
        DateTime(now.year, now.month, now.day - ago),
    ];
    final rows = await db.query(
      'sales',
      columns: ['created_at', 'total'],
      where: 'created_at >= ?',
      whereArgs: [dates.first.millisecondsSinceEpoch],
    );
    final totals = <DateTime, int>{};
    for (final row in rows) {
      final at = DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int);
      final day = DateTime(at.year, at.month, at.day);
      totals[day] = (totals[day] ?? 0) + (row['total'] as int);
    }
    return [for (final day in dates) DayTotal(day, totals[day] ?? 0)];
  }

  Future<DayReport> _loadReport() async {
    final today = _today;
    const salesSum =
        'SELECT SUM(total) FROM sales '
        'WHERE created_at >= ? AND is_debt = ? AND is_transfer = ?';
    final top = await db.rawQuery(
      '''
      SELECT p.name AS name, SUM(i.qty) AS qty, SUM(i.qty * i.price) AS total
      FROM sale_items i
      JOIN sales s ON s.id = i.sale_id
      JOIN products p ON p.id = i.product_id
      WHERE s.created_at >= ?
      GROUP BY p.id ORDER BY total DESC LIMIT 3''',
      [today],
    );
    return DayReport(
      cash: await _sum(salesSum, [today, 0, 0]),
      transfer: await _sum(salesSum, [today, 0, 1]),
      debt: await _sum(salesSum, [today, 1, 0]),
      receipts: await _sum('SELECT COUNT(*) FROM sales WHERE created_at >= ?', [
        today,
      ]),
      debtPaid: await _sum(
        'SELECT SUM(amount) FROM debt_payments WHERE created_at >= ?',
        [today],
      ),
      top: [
        for (final row in top)
          TopProduct(
            row['name'] as String,
            row['qty'] as int,
            row['total'] as int,
          ),
      ],
    );
  }

  Future<int> _sum(String sql, List<Object?> args) async =>
      Sqflite.firstIntValue(await db.rawQuery(sql, args)) ?? 0;
}
