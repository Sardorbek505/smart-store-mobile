import '../format.dart';
import 'models.dart';

/// Текст чека для отправки. [how] — чем оплачено.
String receiptText(Receipt r, String how) =>
    'Smart Store, чек от ${shortDate(r.at)} ${shortTime(r.at)}\n'
    '${r.items}\n'
    '${r.discount > 0 ? 'Скидка: ${money(r.discount)}\n' : ''}'
    'Итого: ${money(r.total)}\n'
    '$how';
