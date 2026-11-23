import '../auth/auth_repository.dart';
import 'display_format.dart';

class StockUnavailableFailure extends AuthFailure {
  const StockUnavailableFailure(super.message,
      {required this.productId,
      required this.productName,
      required this.requested,
      required this.available,
      required this.start,
      required this.end,
      required this.firstUnavailable})
      : super(statusCode: 422);
  final int productId, requested, available;
  final String productName;
  final DateTime start, end, firstUnavailable;

  factory StockUnavailableFailure.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! Map<String, dynamic> ||
        json['message'] is! String ||
        data['product_id'] is! int ||
        data['product_name'] is! String ||
        data['requested_quantity'] is! int ||
        data['available_quantity'] is! int ||
        (data['available_quantity'] as int) < 0) {
      throw const FormatException('Rincian konflik stok tidak valid.');
    }
    DateTime date(String key) {
      final value = data[key];
      final parsed = value is String ? DateTime.tryParse(value) : null;
      if (parsed == null || apiDate(parsed) != value) {
        throw const FormatException('Tanggal konflik stok tidak valid.');
      }
      return parsed;
    }

    return StockUnavailableFailure(json['message'] as String,
        productId: data['product_id'] as int,
        productName: data['product_name'] as String,
        requested: data['requested_quantity'] as int,
        available: data['available_quantity'] as int,
        start: date('start_date'),
        end: date('end_date'),
        firstUnavailable: date('first_unavailable_date'));
  }
}
