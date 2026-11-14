import 'Product.dart';

/// Immutable rental selection with a price snapshot in integer Rupiah.
class Cart {
  final Product product;
  final int numOfItem;
  final int dailyRate;
  final DateTime startDate;
  final DateTime endDate;

  Cart(
      {required this.product,
      required this.numOfItem,
      required DateTime startDate,
      required DateTime endDate,
      int? dailyRate})
      : startDate = dateOnly(startDate),
        endDate = dateOnly(endDate),
        dailyRate = dailyRate ?? product.price.round() {
    if (numOfItem < 1 || numOfItem > product.stock) {
      throw ArgumentError('Jumlah harus antara 1 dan stok katalog.');
    }
    if (this.endDate.isBefore(this.startDate)) {
      throw ArgumentError('Tanggal kembali tidak boleh sebelum tanggal mulai.');
    }
    if (this.dailyRate < 0) throw ArgumentError('Tarif tidak valid.');
  }

  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// UTC calendar arithmetic avoids daylight-saving shifts on other devices.
  static int durationDays(DateTime start, DateTime end) {
    final days = DateTime.utc(end.year, end.month, end.day)
            .difference(DateTime.utc(start.year, start.month, start.day))
            .inDays +
        1;

    return days < 1 ? 1 : days;
  }

  String get id =>
      '${product.id}:${startDate.toIso8601String()}:${endDate.toIso8601String()}';
  int get rentalDays => durationDays(startDate, endDate);
  int get subtotal => dailyRate * numOfItem * rentalDays;
  bool isExpired(DateTime now) => startDate.isBefore(dateOnly(now));

  Cart copyWith({int? numOfItem, DateTime? startDate, DateTime? endDate}) =>
      Cart(
          product: product,
          numOfItem: numOfItem ?? this.numOfItem,
          startDate: startDate ?? this.startDate,
          endDate: endDate ?? this.endDate,
          dailyRate: dailyRate);
}
