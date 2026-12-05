/// Остаток, при котором товар пора докупать.
const lowStockLimit = 3;

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.stock,
  });

  final int id;
  final String name;
  final String barcode;
  final int price; // в тиынах
  final int stock;

  factory Product.fromRow(Map<String, Object?> row) => Product(
    id: row['id'] as int,
    name: row['name'] as String,
    barcode: row['barcode'] as String,
    price: row['price'] as int,
    stock: row['stock'] as int,
  );
}

class CartLine {
  const CartLine(this.product, this.qty);

  final Product product;
  final int qty;

  int get total => product.price * qty;
}

class Debtor {
  const Debtor({
    required this.id,
    required this.name,
    required this.phone,
    required this.balance,
    required this.since,
  });

  final int id;
  final String name;
  final String phone;
  final int balance; // сколько ещё должен, тиыны
  final DateTime? since; // дата самой старой непогашенной покупки

  int daysOld(DateTime now) =>
      since == null ? 0 : now.difference(since!).inDays;

  bool isOverdue(DateTime now) => balance > 0 && daysOld(now) > 30;
}

class DebtSale {
  const DebtSale(this.date, this.total);

  final DateTime date;
  final int total;
}

/// Долги гасятся по порядку: сначала самая старая покупка.
/// Возвращает дату первой покупки, на которую не хватило оплат.
DateTime? oldestUnpaid(List<DebtSale> salesOldestFirst, int paid) {
  var left = paid;
  for (final sale in salesOldestFirst) {
    if (left < sale.total) return sale.date;
    left -= sale.total;
  }
  return null;
}

/// Чек за сегодня: из этого списка можно отменить ошибочную продажу.
class Receipt {
  const Receipt({
    required this.id,
    required this.at,
    required this.total,
    required this.items,
    this.customer,
    this.transfer = false,
    this.discount = 0,
  });

  final int id;
  final DateTime at;
  final int total;
  final String items; // по покупке на строку: «Бур × 6\nБолгарка × 1»
  final String? customer; // имя, если продано в долг
  final bool transfer; // оплачено переводом Kaspi
  final int discount; // скидка на чек, тиыны; total уже с ней
}

/// Строка истории должника: покупка в долг или оплата.
class DebtEntry {
  const DebtEntry(this.at, this.amount, this.items);

  final DateTime at;
  final int amount;
  final String? items; // что взял; null — это оплата

  bool get isPayment => items == null;
}

/// Выручка за один день недельного графика.
class DayTotal {
  const DayTotal(this.day, this.total);

  final DateTime day;
  final int total;
}

/// Фильтр склада на экране «Товары».
enum StockFilter {
  all,
  low,
  out;

  bool matches(int stock) => switch (this) {
    all => true,
    low => stock > 0 && stock <= lowStockLimit,
    out => stock == 0,
  };
}

class TopProduct {
  const TopProduct(this.name, this.qty, this.total);

  final String name;
  final int qty;
  final int total;
}

class DayReport {
  const DayReport({
    this.cash = 0,
    this.transfer = 0,
    this.debt = 0,
    this.receipts = 0,
    this.debtPaid = 0,
    this.top = const [],
  });

  final int cash;
  final int transfer;
  final int debt;
  final int receipts;
  final int debtPaid;
  final List<TopProduct> top;

  int get revenue => cash + transfer + debt;

  int get average => receipts == 0 ? 0 : revenue ~/ receipts;
}
