import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final _points = NumberFormat.decimalPattern('fr');
  static final _currency = NumberFormat.currency(
    locale: 'fr_FR',
    symbol: 'F CFA',
    decimalDigits: 0,
  );
  static final _date = DateFormat('d MMM yyyy', 'fr_FR');
  static final _dateTime = DateFormat('d MMM yyyy · HH:mm', 'fr_FR');

  static String points(num value) => '${_points.format(value)} pts';

  static String currency(num value) => _currency.format(value);

  static String date(DateTime value) => _date.format(value.toLocal());

  static String dateTime(DateTime value) => _dateTime.format(value.toLocal());

  static String phoneBf(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 8) {
      return '+226 ${digits.substring(0, 2)} ${digits.substring(2, 4)} '
          '${digits.substring(4, 6)} ${digits.substring(6)}';
    }
    return raw;
  }
}
