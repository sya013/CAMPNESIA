import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/auth_api_service.dart';
import 'package:shop_app/auth/auth_repository.dart';

AuthApiService serviceReturning(String body, int statusCode) {
  final client = MockClient((_) async => http.Response(body, statusCode));
  addTearDown(client.close);
  return AuthApiService(
      baseUri: Uri.parse('http://example.test/api/v1/'), client: client);
}

void main() {
  test('JSON 401 preserves the server message and field errors', () async {
    final service = serviceReturning(
        jsonEncode({
          'message': 'Sesi berakhir.',
          'errors': {
            'email': ['Akun tidak tersedia.']
          },
        }),
        401);

    await expectLater(
      service.request('GET', 'user'),
      throwsA(isA<AuthFailure>()
          .having((error) => error.statusCode, 'status', 401)
          .having((error) => error.message, 'message', 'Sesi berakhir.')
          .having((error) => error.fieldErrors, 'field errors',
              {'email': 'Akun tidak tersedia.'})),
    );
  });

  test('HTML 401 retains its HTTP status without exposing the body', () async {
    final service = serviceReturning('<html>Unauthorized</html>', 401);

    await expectLater(
      service.request('GET', 'user'),
      throwsA(isA<AuthFailure>()
          .having((error) => error.statusCode, 'status', 401)
          .having((error) => error.message, 'message',
              'Respons layanan tidak dapat dibaca.')
          .having((error) => error.fieldErrors, 'field errors', isEmpty)),
    );
  });

  test('Plain-text 401 retains its HTTP status', () async {
    final service = serviceReturning('Unauthorized', 401);

    await expectLater(
      service.request('GET', 'user'),
      throwsA(isA<AuthFailure>()
          .having((error) => error.statusCode, 'status', 401)
          .having((error) => error.message, 'message',
              'Respons layanan tidak dapat dibaca.')),
    );
  });

  test('Malformed JSON 401 retains its HTTP status', () async {
    final service = serviceReturning('{"message":', 401);

    await expectLater(
      service.request('GET', 'user'),
      throwsA(isA<AuthFailure>()
          .having((error) => error.statusCode, 'status', 401)
          .having((error) => error.message, 'message',
              'Respons layanan tidak dapat dibaca.')),
    );
  });

  test('Non-object JSON 401 retains its HTTP status', () async {
    for (final body in ['[]', 'null', '"Unexpected response"']) {
      final service = serviceReturning(body, 401);

      await expectLater(
        service.request('GET', 'user'),
        throwsA(isA<AuthFailure>()
            .having((error) => error.statusCode, 'status', 401)
            .having((error) => error.message, 'message',
                'Respons layanan tidak dapat dibaca.')),
      );
    }
  });

  test('Empty 401 keeps the existing HTTP-error fallback', () async {
    final service = serviceReturning('', 401);

    await expectLater(
      service.request('GET', 'user'),
      throwsA(isA<AuthFailure>()
          .having((error) => error.statusCode, 'status', 401)
          .having((error) => error.message, 'message',
              'Permintaan belum dapat diproses.')),
    );
  });

  test('Successful JSON responses remain unchanged', () async {
    final response = {
      'data': {'id': 1}
    };
    final service = serviceReturning(jsonEncode(response), 200);

    expect(await service.request('GET', 'products'), response);
  });

  test('Malformed non-401 responses keep the existing format failure', () async {
    for (final statusCode in [200, 400, 403, 422]) {
      final service =
          serviceReturning('<html>Unexpected response</html>', statusCode);

      await expectLater(
        service.request('GET', 'products'),
        throwsA(isA<AuthFailure>()
            .having((error) => error.statusCode, 'status', isNull)
            .having((error) => error.message, 'message',
                'Respons layanan tidak dapat dibaca.')),
      );
    }
  });
}
