import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../strings.dart';
import 'database.dart';
import 'models.dart';

/// Вся работа с данными. После любой записи перечитываем базу
/// и вызываем notifyListeners() — экраны перерисовываются сами.
class Store extends ChangeNotifier {
  Store(this.db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final Database db;
  final DateTime Function() _now;

  List<Product> products = [];
  List<Debtor> debtors = [];
  DayReport report = const DayReport();
  List<Product> popular = []; // что берут чаще всего
  List<Receipt> receipts = []; // сегодняшние чеки, новые сверху
  final Map<int, int> _cart = {}; // id товара -> количество

  static Future<Store> open() async {
    final path = p.join(await getDatabasesPath(), 'smart_store.db');
    final db = await openDatabase(
      path,
      version: 1,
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
      orderBy: 'name',
    )).map(Product.fromRow).toList();
    debtors = await _loadDebtors();
    report = await _loadReport();
    popular = await _loadPopular();
    receipts = await _loadReceipts();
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

  int get cartTotal => cart.fold(0, (sum, line) => sum + line.total);

  int get cartCount => _cart.values.fold(0, (sum, qty) => sum + qty);

  int qtyInCart(int productId) => _cart[productId] ?? 0;

  /// Меняет количество в корзине. Больше остатка положить нельзя.
  bool changeQty(Product product, int delta) {
    final next = (_cart[product.id] ?? 0) + delta;
    if (next > product.stock) return false;
    if (next <= 0) {
      _cart.remove(product.id);
    } else {
      _cart[product.id] = next;
    }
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

  /// Новая цена и приход товара на склад.
  Future<void> updateProduct(
    int id, {
    required int price,
    int received = 0,
  }) async {
    if (price <= 0 || received < 0) throw ArgumentError(S.badPrice);
    await db.rawUpdate(
      'UPDATE products SET price = ?, stock = stock + ? WHERE id = ?',
      [price, received, id],
    );
    await reload();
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
  /// [debtorId] == null значит оплата наличными. Возвращает номер чека.
  Future<int> checkout({int? debtorId}) async {
    final lines = cart;
    if (lines.isEmpty) throw StateError(S.emptyCart);
    final total = cartTotal;
    final id = await db.transaction((txn) async {
      final saleId = await txn.insert('sales', {
        'created_at': now.millisecondsSinceEpoch,
        'total': total,
        'is_debt': debtorId == null ? 0 : 1,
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
      WHERE p.stock > 0
      GROUP BY p.id ORDER BY SUM(i.qty) DESC, p.name LIMIT 4''');
    return rows.map(Product.fromRow).toList();
  }

  Future<List<Receipt>> _loadReceipts() async {
    final rows = await db.rawQuery(
      '''
      SELECT s.id, s.created_at, s.total, c.name AS customer,
        GROUP_CONCAT(p.name || ' × ' || i.qty, ', ') AS items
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
        ),
    ];
  }

  Future<DayReport> _loadReport() async {
    final today = _today;
    const salesSum =
        'SELECT SUM(total) FROM sales WHERE created_at >= ? AND is_debt = ?';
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
      cash: await _sum(salesSum, [today, 0]),
      debt: await _sum(salesSum, [today, 1]),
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
