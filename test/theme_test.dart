import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_store_mobile/theme.dart';

/// Контраст по WCAG: обычный текст читается при 4,5 : 1 и выше.
double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  const pairs = {
    'текст на фоне': (C.ink, C.bg),
    'пояснение на фоне': (C.muted, C.bg),
    'пояснение на карточке': (C.muted, C.card),
    'синий на карточке': (C.blue, C.card),
    'синий на светло-синем': (C.blue, C.blueSoft),
    'белый на синем': (Color(0xFFFFFFFF), C.blue),
    'пояснение на синем': (C.onBlueMuted, C.blue),
    'белый на зелёном': (Color(0xFFFFFFFF), C.green),
    'внимание на карточке': (C.amber, C.card),
    'внимание на фоне': (C.amber, C.bg),
    'ошибка на карточке': (C.red, C.card),
  };

  for (final MapEntry(:key, :value) in pairs.entries) {
    test('контраст: $key', () {
      expect(contrast(value.$1, value.$2), greaterThanOrEqualTo(4.5));
    });
  }
}
