import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0');
final _date = DateFormat('yyyy/MM/dd');
final _month = DateFormat('yyyy/MM');

/// Amounts are stored in yen (no decimals). Change here for other currencies.
String formatMoney(int amount) => '¥${_money.format(amount)}';
String formatDate(DateTime d) => _date.format(d);
String formatMonth(DateTime d) => _month.format(d);
