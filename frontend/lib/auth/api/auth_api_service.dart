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
  AuthApiService({Uri? baseUri, http.Client? client, this.useCookies = false})
    : baseUri = normalizeApiBaseUri(baseUri ?? defaultAuthBaseUri()),
      client = client ?? createAuthHttpClient();

  final Uri baseUri;
  final http.Client client;
  final bool useCookies;

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Uint8List? proof,
    void Function(int sent, int total)? onProgress,
    String? filename,
    String fileField = 'proof',
  }) async {
    final headers = {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (!useCookies && token != null) 'Authorization': 'Bearer $token',
    };
    try {
      final uri = baseUri.resolve(path);
      final encoded = body == null ? null : jsonEncode(body);
      final response = await (switch (method.toUpperCase()) {
        'GET' => client.get(uri, headers: headers),
        'POST' => client.post(uri, headers: headers, body: encoded),
        'PUT' => client.put(uri, headers: headers, body: encoded),
        'PATCH' => client.patch(uri, headers: headers, body: encoded),
        'UPLOAD' => _upload(
          uri,
          headers,
          body!,
          proof!,
          filename!,
          onProgress,
          fileField,
        ),
        _ => throw ArgumentError('Metode HTTP tidak didukung.'),
      }).timeout(const Duration(seconds: 30));
      if (response.statusCode >= 500) {
        throw AuthFailure(
          'Layanan sedang bermasalah. Coba lagi sebentar, ya.',
          statusCode: response.statusCode,
        );
      }
      final Map<String, dynamic> data;
      try {
        final decoded = response.body.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) throw const FormatException();
        data = decoded;
      } on FormatException {
        if (response.statusCode == 401) {
          throw AuthFailure(
            'Respons layanan tidak dapat dibaca.',
            statusCode: response.statusCode,
          );
        }
        rethrow;
      }
      if (response.statusCode >= 400) {
        if (response.statusCode == 422 && data['code'] == 'stock_unavailable') {
          throw StockUnavailableFailure.fromJson(data);
        }
        final errors = data['errors'];
        throw AuthFailure(
          data['message'] is String
              ? data['message'] as String
              : 'Permintaan belum dapat diproses.',
          statusCode: response.statusCode,
          fieldErrors: errors is Map
              ? errors.map(
                  (key, value) => MapEntry(
                    key.toString(),
                    value is List
                        ? value.map((message) => message.toString()).join('\n')
                        : value.toString(),
                  ),
                )
              : const {},
        );
      }
      return data;
    } on AuthFailure {
      rethrow;
    } on TimeoutException {
      throw const AuthFailure(
        'Layanan belum merespons. Silakan coba lagi.',
        kind: AuthFailureKind.network,
      );
    } on http.ClientException {
      throw const AuthFailure(
        'Tidak dapat terhubung ke layanan. Periksa koneksi lalu coba lagi.',
        kind: AuthFailureKind.network,
      );
    } on FormatException {
      throw const AuthFailure(
        'Respons layanan tidak dapat dibaca.',
        kind: AuthFailureKind.response,
      );
    } catch (_) {
      throw const AuthFailure(
        'Tidak dapat terhubung ke layanan. Periksa koneksi lalu coba lagi.',
      );
    }
  }

  Future<http.Response> _upload(
    Uri uri,
    Map<String, String> headers,
    Map<String, dynamic> body,
    Uint8List proof,
    String filename,
    void Function(int sent, int total)? onProgress,
    String fileField,
  ) async {
    final request = _ProgressMultipartRequest(uri, onProgress)
      ..headers.addAll(Map.of(headers)..remove('Content-Type'))
      ..fields.addAll(body.map((key, value) => MapEntry(key, value.toString())))
      ..files.add(
        http.MultipartFile.fromBytes(fileField, proof, filename: filename),
      );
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
    return http.ByteStream(
      super.finalize().map((chunk) {
        sent += chunk.length;
        onProgress?.call(sent, total);
        return chunk;
      }),
    );
  }
}
