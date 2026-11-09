import 'package:flutter/foundation.dart';

/// One server configuration for all REST repositories, never for individual UI.
Uri defaultAuthBaseUri() {
  const configured = String.fromEnvironment('CAMPNESIA_API_BASE_URL');
  if (configured.isNotEmpty) {
    return normalizeApiBaseUri(Uri.parse(configured));
  }
  final host = kIsWeb
      ? Uri.base.host
      : defaultTargetPlatform == TargetPlatform.android
          ? '10.0.2.2'
          : '127.0.0.1';
  return Uri(scheme: 'http', host: host, port: 8081, path: '/api/v1/');
}

Uri normalizeApiBaseUri(Uri uri) {
  if (!const ['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw ArgumentError(
        'CAMPNESIA_API_BASE_URL harus berupa URL HTTP/HTTPS absolut '
        'tanpa kredensial, query, atau fragment.');
  }
  // Uri.resolve would otherwise replace the last API path segment.
  return uri.path.endsWith('/') ? uri : uri.replace(path: '${uri.path}/');
}
