import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_repository.dart';

const user = {
  'id': 9,
  'name': 'Ayu',
  'email': 'ayu@example.com',
  'phone': '081234567890'
};
const registration = RegistrationInput(
    name: ' Ayu ',
    email: ' AYU@example.com ',
    phone: '0812-3456-7890',
    password: 'Camp2026!',
    confirmation: 'Camp2026!');

class NoWebTokenStorage implements SessionTokenStore {
  @override
  Future<String?> read() => throw StateError('Web must use HttpOnly cookies');
  @override
  Future<void> write(String token) =>
      throw StateError('Web must use HttpOnly cookies');
  @override
  Future<void> clear() => throw StateError('Web must use HttpOnly cookies');
}

void main() {
  test('Server errors show a recovery message without database details',
      () async {
    for (final body in [
      jsonEncode({'message': 'SQLSTATE secret database details'}),
      '<html>Service unavailable</html>',
    ]) {
      final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        tokenStore: MemorySessionTokenStore(),
        client: MockClient((_) async => http.Response(body, 503)),
      );
      await expectLater(
        repo.signIn('ayu@example.com', 'CampingBaru2026!'),
        throwsA(isA<AuthFailure>()
            .having((error) => error.statusCode, 'status', 503)
            .having((error) => error.message, 'message',
                'Layanan sedang bermasalah. Coba lagi sebentar, ya.')),
      );
    }
  });

  test('Custom API URLs retain their prefix without a trailing slash',
      () async {
    final repo = ApiAuthRepository(
      baseUri: Uri.parse('https://api.campnesia.test/development/api/v1'),
      useCookies: false,
      tokenStore: MemorySessionTokenStore(),
      client: MockClient((request) async {
        expect(request.url.toString(),
            'https://api.campnesia.test/development/api/v1/register');
        return http.Response(jsonEncode({'user': user}), 201);
      }),
    );
    await repo.register(registration);
  });

  test('Invalid server configuration fails before sending credentials', () {
    for (final url in [
      '/api/v1/',
      'ftp://localhost/api/v1/',
      'https://user:secret@example.com/api/v1/',
      'https://example.com/api/v1/?token=secret',
      'https://example.com/api/v1/#fragment',
    ]) {
      expect(() => ApiAuthRepository(baseUri: Uri.parse(url)),
          throwsArgumentError);
    }
  });

  test('Rejected credentials and connection failures never create a session',
      () async {
    final store = MemorySessionTokenStore();
    var offline = false;
    final repo = ApiAuthRepository(
      baseUri: Uri.parse('http://localhost/api/v1/'),
      useCookies: false,
      tokenStore: store,
      client: MockClient((request) async {
        if (offline) throw http.ClientException('API unavailable');
        return http.Response(
            jsonEncode({'message': 'Email atau password tidak sesuai.'}), 401);
      }),
    );
    await expectLater(
        repo.signIn('unregistered@example.org', 'CampingBaru2026!'),
        throwsA(isA<AuthFailure>()
            .having((error) => error.statusCode, 'status', 401)));
    expect(await store.read(), isNull);
    offline = true;
    await expectLater(repo.signIn('ayu@example.com', 'CampingBaru2026!'),
        throwsA(isA<AuthFailure>()));
    expect(await store.read(), isNull);
  });

  test('Register sends validated fields, never creates a client session',
      () async {
    final store = MemorySessionTokenStore();
    final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        tokenStore: store,
        useCookies: false,
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/register');
          expect(jsonDecode(request.body), {
            'name': 'Ayu',
            'email': 'ayu@example.com',
            'phone': '081234567890',
            'password': 'Camp2026!',
            'password_confirmation': 'Camp2026!',
          });
          return http.Response(jsonEncode({'user': user}), 201);
        }));
    expect((await repo.register(registration)).email, 'ayu@example.com');
    expect(await store.read(), isNull);
  });

  test('Native API login, restore and logout use the injected secure store',
      () async {
    final store = MemorySessionTokenStore();
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(
            jsonEncode({
              'data': {'user': user, 'token': 'server-session-value'}
            }),
            200);
      }
      expect(request.headers['authorization'], 'Bearer server-session-value');
      if (request.url.path.endsWith('/logout')) return http.Response('', 204);
      return http.Response(jsonEncode({'user': user}), 200);
    });
    ApiAuthRepository repository() => ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        client: client,
        tokenStore: store,
        useCookies: false);
    final first = repository();
    await first.signIn('ayu@example.com', 'Camp2026!');
    expect(await store.read(), 'server-session-value');
    final restarted = repository();
    expect((await restarted.restoreSession())?.id, 9);
    await restarted.signOut();
    expect(await store.read(), isNull);
    expect(await repository().restoreSession(), isNull);
  });

  test('Web API sessions never read or write JS token storage', () async {
    final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        useCookies: true,
        tokenStore: NoWebTokenStorage(),
        client: MockClient((request) async {
          expect(request.headers.containsKey('authorization'), isFalse);
          if (request.url.path.endsWith('/logout')) {
            return http.Response('', 204);
          }
          return http.Response(jsonEncode({'user': user}), 200);
        }));
    await repo.signIn('ayu@example.com', 'Camp2026!');
    expect((await repo.restoreSession())?.id, 9);
    await repo.signOut();
  });

  test(
      'Duplicate email maps to field error; expired native sessions are cleared',
      () async {
    final store = MemorySessionTokenStore();
    await store.write('expired-session');
    final repo = ApiAuthRepository(
        baseUri: Uri.parse('http://localhost/api/v1/'),
        useCookies: false,
        tokenStore: store,
        client: MockClient((request) async {
          if (request.url.path.endsWith('/register')) {
            return http.Response(
                jsonEncode({
                  'message': 'Email sudah terdaftar.',
                  'errors': {'email': 'Gunakan alamat email lain.'}
                }),
                422);
          }
          return http.Response(
              jsonEncode({'message': 'Silakan masuk kembali.'}), 401);
        }));
    await expectLater(
        repo.register(registration),
        throwsA(isA<AuthFailure>().having((error) => error.fieldErrors['email'],
            'email error', 'Gunakan alamat email lain.')));
    expect(await repo.restoreSession(), isNull);
    expect(await store.read(), isNull);
  });
}
