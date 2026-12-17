import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: '₱',
    decimalDigits: 2,
  );

  static final DateFormat _dateTimeFormat = DateFormat('MMM dd, yyyy HH:mm');
  static final DateFormat _dateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat _shortDateFormat = DateFormat('MM/dd/yyyy');

  static String currency(double amount) {
    return _currencyFormat.format(amount);
  }

  static String dateTime(DateTime dt) {
    return _dateTimeFormat.format(dt);
  }

  static String date(DateTime dt) {
    return _dateFormat.format(dt);
  }

  static String shortDate(DateTime dt) {
    return _shortDateFormat.format(dt);
  }

  static String titleCase(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }
}
