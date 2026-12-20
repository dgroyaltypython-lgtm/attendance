import 'package:intl/intl.dart';

final DateFormat dayFormatter = DateFormat('dd MMM yyyy');
final DateFormat monthFormatter = DateFormat('MMMM yyyy');
final DateFormat timeFormatter = DateFormat('hh:mm a');
final DateFormat dateTimeFormatter = DateFormat('dd MMM, hh:mm a');
final NumberFormat currencyFormatter = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

String money(num amount) => currencyFormatter.format(amount);
String readableTime(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  return timeFormatter.format(DateTime.parse(iso).toLocal());
}
