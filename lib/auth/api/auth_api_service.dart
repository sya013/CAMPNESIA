import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../auth_repository.dart';
import '../../helper/stock_unavailable.dart';
import 'auth_http_client.dart';

/// JSON transport only; repositories own session storage and model mapping.
class AuthApiService {
  AuthApiService(
      {Uri? baseUri,
      http.Client? client,
      this.useCookies = false,
      this.timeout = const Duration(seconds: 30)})
      : baseUri = normalizeApiBaseUri(baseUri ?? defaultAuthBaseUri()),
        client = client ?? createAuthHttpClient();

  final Uri baseUri;
  final http.Client client;
  final bool useCookies;
  final Duration timeout;

  Future<Map<String, dynamic>> request(String method, String path,
      {Map<String, dynamic>? body,
      Map<String, String>? query,
      String serverErrorMessage =
          'Layanan sedang bermasalah. Coba lagi sebentar, ya.',
      String? token,
      Uint8List? proof,
      void Function(int sent, int total)? onProgress,
      String? filename}) async {
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (!useCookies && token != null) 'Authorization': 'Bearer $token',
    };
    try {
      final resolved = baseUri.resolve(path);
      final uri =
          query == null ? resolved : resolved.replace(queryParameters: query);
      final encoded = body == null ? null : jsonEncode(body);
      final response = await (switch (method.toUpperCase()) {
        'GET' => client.get(uri, headers: headers),
        'POST' => client.post(uri, headers: headers, body: encoded),
        'PUT' => client.put(uri, headers: headers, body: encoded),
        'UPLOAD' => _upload(uri, headers, body!, proof!, filename!, onProgress),
        _ => throw ArgumentError('Metode HTTP tidak didukung.'),
      })
          .timeout(timeout);
      if (response.statusCode >= 500) {
        throw AuthFailure(
          serverErrorMessage,
          statusCode: response.statusCode,
        );
      }
      final data = _decode(response);
      if (response.statusCode >= 400) {
        if (response.statusCode == 422 && data['code'] == 'stock_unavailable') {
          throw StockUnavailableFailure.fromJson(data);
        }
        final errors = data['errors'];
        throw AuthFailure(
          data['message'] is String
              ? _message(data['message'] as String)
              : 'Permintaan belum dapat diproses.',
          statusCode: response.statusCode,
          fieldErrors: errors is Map
              ? errors.map((key, value) => MapEntry(
                  key.toString(),
                  _message(value is List
                      ? value.map((message) => message.toString()).join('\n')
                      : value.toString())))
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

  String _message(String value) => value
      .replaceAll(RegExp(r'\bSurel\b'), 'Email')
      .replaceAll(RegExp(r'\bsurel\b'), 'email')
      .replaceAll(RegExp(r'\bPassword\b'), 'Kata sandi')
      .replaceAll(RegExp(r'\bpassword\b'), 'kata sandi');

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final data = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
      if (data is! Map<String, dynamic>) throw const FormatException();
      return data;
    } on FormatException {
      // An invalid error body must not hide the HTTP authentication status.
      if (response.statusCode == 401) {
        throw const AuthFailure('Silakan masuk kembali.', statusCode: 401);
      }
      rethrow;
    }
  }

  Future<http.Response> _upload(
      Uri uri,
      Map<String, String> headers,
      Map<String, dynamic> body,
      Uint8List proof,
      String filename,
      void Function(int sent, int total)? onProgress) async {
    final request = _ProgressMultipartRequest(uri, onProgress)
      ..headers.addAll(Map.of(headers)..remove('Content-Type'))
      ..fields.addAll(body.map((key, value) => MapEntry(key, value.toString())))
      ..files.add(
          http.MultipartFile.fromBytes('proof', proof, filename: filename));
    return http.Response.fromStream(await client.send(request));
  }
}

class _ProgressMultipartRequest extends http.MultipartRequest {
  _ProgressMultipartRequest(Uri uri, this.onProgress) : super('POST', uri);
  final void Function(int sent, int total)? onProgress;
  @override
  http.ByteStream finalize() {
    final total = contentLength;
    var sent = 0;
    return http.ByteStream(super.finalize().map((chunk) {
      sent += chunk.length;
      onProgress?.call(sent, total);
      return chunk;
    }));
  }
}
