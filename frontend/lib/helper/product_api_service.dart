import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/product.dart';
import '../models/product_availability.dart';
import '../auth/auth_repository.dart';
import 'display_format.dart';

class ProductApiService {
  ProductApiService({Uri? baseUri, http.Client? client})
    : _baseUri = baseUri,
      _client = client;
  final Uri? _baseUri;
  final http.Client? _client;

  Future<List<Product>> fetchProducts() => _fetchProducts();

  Future<List<Product>> fetchAvailableProducts(DateTime start, DateTime end) =>
      _fetchProducts(start: start, end: end);

  Future<List<Product>> _fetchProducts({DateTime? start, DateTime? end}) async {
    final baseUri = normalizeApiBaseUri(_baseUri ?? defaultAuthBaseUri());
    final client = _client ?? http.Client();
    final products = <Product>[];

    var page = 1;
    var lastPage = 1;

    try {
      do {
        final uri = baseUri
            .resolve('products')
            .replace(
              queryParameters: {
                'page': '$page',
                if (start != null && end != null) 'start_date': apiDate(start),
                if (start != null && end != null) 'end_date': apiDate(end),
              },
            );

        final response = await client
            .get(uri, headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 30));

        if (response.statusCode != 200) {
          throw Exception('Produk gagal dimuat. HTTP ${response.statusCode}.');
        }

        final decoded = jsonDecode(response.body);

        if (decoded is! Map<String, dynamic> ||
            decoded['data'] is! List ||
            decoded['meta'] is! Map<String, dynamic>) {
          throw const FormatException('Format daftar produk tidak valid.');
        }

        final meta = decoded['meta'] as Map<String, dynamic>;
        final totalPages = meta['last_page'];

        if (totalPages is! int || totalPages < 1) {
          throw const FormatException('Pagination produk tidak valid.');
        }

        lastPage = totalPages;

        for (final item in decoded['data'] as List) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Data produk tidak valid.');
          }

          final productJson = Map<String, dynamic>.from(item);
          final imagePath = productJson['image'];

          if (imagePath is String && imagePath.isNotEmpty) {
            productJson['image_url'] = baseUri
                .replace(path: '/storage/$imagePath')
                .toString();
          }

          products.add(Product.fromJson(productJson));
        }

        page++;
      } while (page <= lastPage);

      return products;
    } finally {
      if (_client == null) client.close();
    }
  }

  Future<Map<String, dynamic>> _availabilityData(
    String path,
    Map<String, String> query,
  ) async {
    final client = _client ?? http.Client();
    try {
      final uri = normalizeApiBaseUri(_baseUri ?? defaultAuthBaseUri())
          .resolve(path)
          .replace(queryParameters: query);
      final response = await client
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw const AuthFailure(
          'Ketersediaan belum dapat dimuat. Silakan coba lagi.',
        );
      }
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> ||
          json['data'] is! Map<String, dynamic>) {
        throw const FormatException('Respons ketersediaan tidak valid.');
      }
      return json['data'] as Map<String, dynamic>;
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Ketersediaan belum dapat dimuat. Periksa koneksi lalu coba lagi.',
      );
    } finally {
      if (_client == null) client.close();
    }
  }

  Future<ProductAvailability> fetchAvailability(
    int productId,
    DateTime start,
    DateTime end,
  ) async {
    final result = ProductAvailability.fromJson(
      await _availabilityData('products/$productId/availability', {
        'start_date': apiDate(start),
        'end_date': apiDate(end),
      }),
    );
    if (result.productId != productId ||
        result.start != start ||
        result.end != end) {
      throw const FormatException('Rentang respons ketersediaan tidak sesuai.');
    }
    return result;
  }

  Future<Set<DateTime>> fetchUnavailableDates(
    int productId,
    DateTime first,
    DateTime last,
  ) async {
    final months = <DateTime>[];
    for (
      var month = DateTime(first.year, first.month);
      !month.isAfter(last);
      month = DateTime(month.year, month.month + 1)
    ) {
      months.add(month);
    }
    final results = await Future.wait(
      months.map((month) async {
        final data = await _availabilityData(
          'products/$productId/unavailable-dates',
          {'month': apiMonth(month)},
        );
        if (data['product_id'] != productId ||
            data['month'] != apiMonth(month) ||
            data['unavailable_dates'] is! List) {
          throw const FormatException('Data tanggal penuh tidak valid.');
        }
        return (data['unavailable_dates'] as List).map((value) {
          final date = value is String ? DateTime.tryParse(value) : null;
          if (date == null ||
              apiDate(date) != value ||
              apiMonth(date) != apiMonth(month)) {
            throw const FormatException('Tanggal penuh tidak valid.');
          }
          return date;
        }).toSet();
      }),
    );
    return results.expand((dates) => dates).toSet();
  }
}
