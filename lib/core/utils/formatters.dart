import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final _points = NumberFormat.decimalPattern('fr');
  static final _currency = NumberFormat.currency(
    locale: 'fr_FR',
    symbol: 'F CFA',
    decimalDigits: 0,
  );

  static String points(num value) => '${_points.format(value)} pts';

  static String currency(num value) => _currency.format(value);

  static String date(DateTime value) {
    try {
      return DateFormat('d MMM yyyy', 'fr_FR').format(value.toLocal());
    } catch (_) {
      final d = value.toLocal();
      return '${d.day}/${d.month}/${d.year}';
    }
  }

  static String dateTime(DateTime value) {
    try {
      return DateFormat('d MMM yyyy · HH:mm', 'fr_FR').format(value.toLocal());
    } catch (_) {
      final d = value.toLocal();
      return '${d.day}/${d.month}/${d.year} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    }
  }

  static String phoneBf(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 8) {
      return '+226 ${digits.substring(0, 2)} ${digits.substring(2, 4)} '
          '${digits.substring(4, 6)} ${digits.substring(6)}';
    }
    if (digits.length == 11 && digits.startsWith('226')) {
      final local = digits.substring(3);
      return '+226 ${local.substring(0, 2)} ${local.substring(2, 4)} '
          '${local.substring(4, 6)} ${local.substring(6)}';
    }
    return raw;
  }
}
