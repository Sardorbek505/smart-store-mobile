/// Номер только цифрами в международном виде: 8 701… → 7701…
String phoneDigits(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 11 && digits.startsWith('8')) {
    return '7${digits.substring(1)}';
  }
  if (digits.length == 10) return '7$digits';
  return digits;
}

Uri callLink(String phone) => Uri.parse('tel:+${phoneDigits(phone)}');

/// Открывает чат в WhatsApp с готовым текстом. Отправляет сам продавец.
Uri whatsappLink(String phone, String text) => Uri.parse(
  'https://wa.me/${phoneDigits(phone)}?text=${Uri.encodeComponent(text)}',
);

/// WhatsApp с готовым текстом: кому отправить, выбирает продавец.
Uri shareLink(String text) =>
    Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
