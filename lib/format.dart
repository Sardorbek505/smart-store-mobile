/// Деньги везде хранятся целым числом тиынов (1 ₸ = 100 тиынов),
/// чтобы не было ошибок округления, как у double.
String money(int tiyn) {
  final sign = tiyn < 0 ? '−' : '';
  final abs = tiyn.abs();
  final tenge = abs ~/ 100;
  final rest = abs % 100;
  final tail = rest == 0 ? '' : ',${rest.toString().padLeft(2, '0')}';
  return '$sign${groupDigits(tenge)}$tail ₸';
}

/// 1234567 -> "1 234 567" (с неразрывным пробелом).
String groupDigits(int value) {
  final digits = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(' ');
    out.write(digits[i]);
  }
  return out.toString();
}

String shortTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String shortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
