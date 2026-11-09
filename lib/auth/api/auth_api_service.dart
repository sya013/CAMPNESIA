import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../auth_repository.dart';
import 'auth_http_client.dart';

/// JSON transport only; repositories own session storage and model mapping.
class AuthApiService {
  AuthApiService({Uri? baseUri, http.Client? client, this.useCookies = kIsWeb})
      : baseUri = normalizeApiBaseUri(baseUri ?? defaultAuthBaseUri()),
        client = client ?? createAuthHttpClient();

  final Uri baseUri;
  final http.Client client;
  final bool useCookies;

  Future<Map<String, dynamic>> request(String method, String path,
      {Map<String, dynamic>? body, String? token}) async {
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (!useCookies && token != null) 'Authorization': 'Bearer $token',
    };
    try {
      final uri = baseUri.resolve(path);
      final response = await (method == 'GET'
              ? client.get(uri, headers: headers)
              : client.post(uri,
                  headers: headers,
                  body: body == null ? null : jsonEncode(body)))
          .timeout(const Duration(seconds: 30));
      final data = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (data is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode >= 400) {
        final errors = data['errors'];
        throw AuthFailure(
          data['message'] is String
              ? data['message'] as String
              : 'Permintaan belum dapat diproses.',
          statusCode: response.statusCode,
          fieldErrors: errors is Map
              ? errors.map(
                  (key, value) => MapEntry(key.toString(), value.toString()))
              : const {},
        );
      }
      return data;
    } on AuthFailure {
      rethrow;
    } on TimeoutException {
      throw const AuthFailure('Layanan belum merespons. Silakan coba lagi.');
    } on FormatException {
      throw const AuthFailure('Respons layanan tidak dapat dibaca.');
    } catch (_) {
      throw const AuthFailure(
          'Tidak dapat terhubung ke layanan. Periksa koneksi lalu coba lagi.');
    }
  }
}
