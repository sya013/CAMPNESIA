import 'dart:convert';
import 'dart:io';

import 'package:campnesia_auth_server/auth_server.dart';
import 'package:test/test.dart';

Map<String, dynamic> registration(String email) => {
  'name': 'Ayu Lestari',
  'email': email,
  'phone': '081234567890',
  'password': 'CampingBaru2026!',
  'password_confirmation': 'CampingBaru2026!',
};

void main() {
  test(
    'Accounts, independent salts and sessions persist; passwords never do',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'campnesia-auth-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final path = '${directory.path}/auth.sqlite';
      var db = AuthDatabase(path, passwordIterations: 1000);
      final first = await db.register(registration('Ayu@Example.com'));
      final second = await db.register(registration('budi@example.com'));
      expect(first['id'], isNot(second['id']));
      final rows = db.database.select('SELECT * FROM users');
      expect(rows[0]['password_hash'], isNot('CampingBaru2026!'));
      expect(rows[0]['password_hash'], isNot(rows[1]['password_hash']));
      expect(rows[0]['password_salt'], isNot(rows[1]['password_salt']));
      expect(rows[0].keys, isNot(contains('password')));
      expect(first.keys.toSet(), {'id', 'name', 'email', 'phone'});
      expect(
        (await db.login(' AYU@example.com ', 'CampingBaru2026!'))['id'],
        first['id'],
      );
      await expectLater(
        db.login('ayu@example.com', 'WrongPassword!'),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 401)),
      );
      await expectLater(
        db.register(registration('ayu@example.com')),
        throwsA(isA<ApiError>().having((e) => e.status, 'status', 422)),
      );
      final token = db.createSession(first['id'] as int);
      expect(
        db.database
            .select('SELECT token_hash FROM sessions')
            .single['token_hash'],
        isNot(token),
      );
      db.close();
      db = AuthDatabase(path, passwordIterations: 1000);
      expect(db.session(token)?['email'], 'ayu@example.com');
      expect(
        (await db.login('budi@example.com', 'CampingBaru2026!'))['id'],
        second['id'],
      );
      db.revoke(token);
      expect(db.session(token), isNull);
      db.close();
    },
  );

  test(
    'Registration validates all five fields and concurrent duplicate emails',
    () async {
      final db = AuthDatabase(':memory:', passwordIterations: 1000);
      addTearDown(db.close);
      await expectLater(
        db.register({}),
        throwsA(
          isA<ApiError>().having(
            (e) => e.errors.keys.toSet(),
            'fields',
            containsAll([
              'name',
              'email',
              'phone',
              'password',
              'password_confirmation',
            ]),
          ),
        ),
      );
      final invalid = registration('ayu@-example.com')
        ..['password_confirmation'] = 'other';
      await expectLater(
        db.register(invalid),
        throwsA(
          isA<ApiError>().having(
            (e) => e.errors.keys.toSet(),
            'fields',
            containsAll(['email', 'password_confirmation']),
          ),
        ),
      );
      final outcomes = await Future.wait(
        List.generate(2, (_) async {
          try {
            await db.register(registration('same@example.com'));
            return 201;
          } on ApiError catch (e) {
            return e.status;
          }
        }),
      );
      expect(outcomes, unorderedEquals([201, 422]));
      expect(
        db.database
            .select('SELECT COUNT(*) AS count FROM users')
            .single['count'],
        1,
      );
    },
  );

  test(
    'HTTP browser cookie, native token, CORS, logout and expired sessions',
    () async {
      final db = AuthDatabase(':memory:', passwordIterations: 1000);
      final api = AuthServer(db);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(api.handle);
      final client = HttpClient();
      addTearDown(() async {
        client.close(force: true);
        await server.close(force: true);
        db.close();
      });
      Future<({int status, Map<String, dynamic> data, String? cookie})> call(
        String path, {
        String method = 'POST',
        Map<String, dynamic>? body,
        String? origin,
        String? cookie,
        String? token,
      }) async {
        final request = await client.openUrl(
          method,
          Uri.parse('http://127.0.0.1:${server.port}/api/v1/auth/$path'),
        );
        if (origin != null) request.headers.set('Origin', origin);
        if (cookie != null) request.headers.set('Cookie', cookie);
        if (token != null)
          request.headers.set('Authorization', 'Bearer $token');
        if (body != null) {
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(body));
        }
        final response = await request.close();
        final text = await utf8.decoder.bind(response).join();
        return (
          status: response.statusCode,
          data: text.isEmpty
              ? <String, dynamic>{}
              : jsonDecode(text) as Map<String, dynamic>,
          cookie: response.headers.value('set-cookie'),
        );
      }

      final created = await call(
        'register',
        body: registration('web@example.com'),
        origin: 'http://localhost:8080',
      );
      expect(created.status, 201);
      expect(created.cookie, isNull);
      expect(created.data.containsKey('token'), isFalse);
      expect(created.data['user'], isNot(contains('password_hash')));
      expect((await call('session', method: 'GET')).status, 401);
      final duplicate = await call(
        'register',
        body: registration(' WEB@EXAMPLE.COM '),
      );
      expect(duplicate.status, 422);
      expect(duplicate.data['errors'], contains('email'));
      final unknown = await call(
        'login',
        body: registration('unregistered@company.co.id'),
      );
      expect(unknown.status, 401);
      expect(unknown.cookie, isNull);
      final wrongPassword = await call(
        'login',
        body: registration('web@example.com')..['password'] = 'WrongPassword!',
      );
      expect(wrongPassword.status, 401);
      expect(wrongPassword.cookie, isNull);
      expect(
        db.database
            .select('SELECT COUNT(*) AS count FROM users')
            .single['count'],
        1,
      );
      final denied = await call(
        'login',
        body: registration('web@example.com'),
        origin: 'http://untrusted.example',
      );
      expect(denied.status, 403);
      final login = await call(
        'login',
        body: registration('web@example.com'),
        origin: 'http://localhost:8080',
      );
      expect(login.status, 200);
      expect(login.data.containsKey('token'), isFalse);
      expect(login.cookie!.toLowerCase(), contains('httponly'));
      expect(login.cookie!.toLowerCase(), contains('samesite=strict'));
      final cookie = login.cookie!.split(';').first;
      expect(
        (await call('session', method: 'GET', cookie: cookie)).status,
        200,
      );
      expect(
        (await call(
          'logout',
          cookie: cookie,
          origin: 'http://localhost:8080',
        )).status,
        204,
      );
      expect(
        (await call('session', method: 'GET', cookie: cookie)).status,
        401,
      );
      final native = await call('login', body: registration('web@example.com'));
      final token = native.data['token'] as String;
      expect((await call('session', method: 'GET', token: token)).status, 200);
      db.database.execute('UPDATE sessions SET expires_at = 0');
      expect((await call('session', method: 'GET', token: token)).status, 401);
    },
  );

  test(
    'Registration accepts multiple email providers and custom domains',
    () async {
      final db = AuthDatabase(':memory:', passwordIterations: 1000);
      addTearDown(db.close);
      for (final email in [
        'pendaki@gmail.com',
        'pendaki@yahoo.com',
        'pendaki@outlook.com',
        'pendaki+camp@company.co.id',
        'pendaki@university.ac.id',
      ]) {
        final account = await db.register(registration(email));
        expect(account['email'], email);
        expect(
          (await db.login(email, 'CampingBaru2026!'))['id'],
          account['id'],
        );
      }
    },
  );
}
