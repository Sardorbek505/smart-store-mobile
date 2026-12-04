import 'models.dart';

String _plain(String text) => text.toLowerCase().replaceAll('ё', 'е');

/// Подходит ли товар: каждое слово запроса есть в названии или штрихкоде.
bool matchesQuery(Product product, String query) {
  final text = _plain('${product.name} ${product.barcode}');
  return _plain(query).split(RegExp(r'\s+')).every(text.contains);
}
