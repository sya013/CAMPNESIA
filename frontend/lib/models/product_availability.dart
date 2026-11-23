import '../helper/display_format.dart';

class ProductAvailability {
  const ProductAvailability(
      {required this.productId,
      required this.start,
      required this.end,
      required this.minimum,
      required this.days});
  final int productId, minimum;
  final DateTime start, end;
  final Map<DateTime, int> days;

  factory ProductAvailability.fromJson(Map<String, dynamic> json) {
    final productId = json['product_id'];
    final minimum = json['minimum_available'];
    final start = DateTime.tryParse(json['start_date']?.toString() ?? '');
    final end = DateTime.tryParse(json['end_date']?.toString() ?? '');
    final rows = json['days'];
    if (productId is! int ||
        minimum is! int ||
        minimum < 0 ||
        start == null ||
        end == null ||
        end.isBefore(start) ||
        rows is! List) {
      throw const FormatException('Data ketersediaan tidak valid.');
    }
    final days = <DateTime, int>{};
    var expected = start;
    for (final row in rows) {
      if (row is! Map ||
          row['date'] != apiDate(expected) ||
          row['available'] is! int ||
          (row['available'] as int) < 0) {
        throw const FormatException('Rincian harian ketersediaan tidak valid.');
      }
      days[expected] = row['available'] as int;
      expected = DateTime(expected.year, expected.month, expected.day + 1);
    }
    if (days.isEmpty ||
        days.keys.last != end ||
        days.values.reduce((a, b) => a < b ? a : b) != minimum) {
      throw const FormatException('Rentang ketersediaan tidak lengkap.');
    }
    return ProductAvailability(
        productId: productId,
        start: start,
        end: end,
        minimum: minimum,
        days: Map.unmodifiable(days));
  }
}
