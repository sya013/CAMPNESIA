import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/rental_package.dart';
import '../auth/auth_repository.dart';
import 'display_format.dart';

class RentalPackageApiService {
  RentalPackageApiService({this.baseUri, this.client});

  final Uri? baseUri;
  final http.Client? client;

  Uri get _apiBaseUri => normalizeApiBaseUri(baseUri ?? defaultAuthBaseUri());

  Future<dynamic> _getData(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final httpClient = client ?? http.Client();

    try {
      final uri = _apiBaseUri
          .resolve(path)
          .replace(queryParameters: queryParameters);

      final response = await httpClient
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw AuthFailure(
          'Data paket gagal dimuat. HTTP ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic> || !decoded.containsKey('data')) {
        throw const FormatException('Format respons paket tidak valid.');
      }

      return decoded['data'];
    } on AuthFailure {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Data paket belum dapat dimuat. '
        'Periksa koneksi lalu coba lagi.',
      );
    } finally {
      if (client == null) {
        httpClient.close();
      }
    }
  }

  String _resolveImage(String imagePath) {
    final uri = Uri.tryParse(imagePath);

    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return imagePath;
    }

    return _apiBaseUri.replace(path: '/storage/$imagePath').toString();
  }

  RentalPackage _parsePackage(Map<String, dynamic> data) {
    final packageJson = Map<String, dynamic>.from(data);

    final packageImage = packageJson['image'];

    if (packageImage is String && packageImage.isNotEmpty) {
      packageJson['image'] = _resolveImage(packageImage);
    }

    final items = packageJson['items'];

    if (items is List) {
      packageJson['items'] = items.map((item) {
        final itemJson = Map<String, dynamic>.from(item as Map);

        final productJson = Map<String, dynamic>.from(
          itemJson['product'] as Map,
        );

        final imagePath = productJson['image'];

        if (imagePath is String && imagePath.isNotEmpty) {
          productJson['image_url'] = _resolveImage(imagePath);
        }

        itemJson['product'] = productJson;

        return itemJson;
      }).toList();
    }

    return RentalPackage.fromJson(packageJson);
  }

  Future<List<RentalPackage>> fetchPackages() async {
    final data = await _getData('rental-packages');

    if (data is! List) {
      throw const FormatException('Format daftar paket tidak valid.');
    }

    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Data paket tidak valid.');
      }

      return _parsePackage(item);
    }).toList();
  }

  Future<RentalPackage> fetchPackageDetail(int packageId) async {
    final data = await _getData('rental-packages/$packageId');

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Format detail paket tidak valid.');
    }

    final package = _parsePackage(data);

    if (package.id != packageId) {
      throw const FormatException('Detail paket tidak sesuai.');
    }

    return package;
  }

  Future<Map<String, dynamic>> fetchAvailability(
    int packageId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    final data = await _getData(
      'rental-packages/$packageId/availability',
      queryParameters: {
        'start_date': apiDate(startDate),
        'end_date': apiDate(endDate),
      },
    );

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Format ketersediaan paket tidak valid.');
    }

    if (data['package_id'] != packageId ||
        data['start_date'] != apiDate(startDate) ||
        data['end_date'] != apiDate(endDate) ||
        data['is_available'] is! bool ||
        data['available_packages'] is! int ||
        data['items'] is! List) {
      throw const FormatException('Data ketersediaan paket tidak sesuai.');
    }

    return data;
  }
}
