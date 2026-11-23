import 'dart:convert';
import 'dart:io';

import 'package:campnesia_auth_server/auth_server.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Profile and rental HTTP endpoints persist data, scope accounts, and calculate authoritative totals',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'campnesia-rental-test-',
      );
      final path = '${directory.path}/test.sqlite';
      var db = AuthDatabase(path, passwordIterations: 1000);
      var closed = false;
      final api = AuthServer(db);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen(api.handle);
      final client = HttpClient();
      addTearDown(() async {
        client.close(force: true);
        await server.close(force: true);
        if (!closed) db.close();
        await directory.delete(recursive: true);
      });
      Map<String, dynamic> registration(String email) => {
        'name': 'Ayu',
        'email': email,
        'phone': '081234567890',
        'password': 'Camping2026!',
        'password_confirmation': 'Camping2026!',
      };
      final user = await db.register(registration('ayu@example.test'));
      final other = await db.register(registration('budi@example.test'));
      final token = db.createSession(user['id'] as int);
      final otherToken = db.createSession(other['id'] as int);
      Future<({int status, Map<String, dynamic> body})> call(
        String path, {
        String method = 'GET',
        String? credential,
        Map<String, dynamic>? body,
        bool cookie = false,
        String? origin,
      }) async {
        final request = await client.openUrl(
          method,
          Uri.parse('http://127.0.0.1:${server.port}/api/v1/auth/$path'),
        );
        if (credential != null)
          request.headers.set(
            cookie ? 'Cookie' : 'Authorization',
            cookie ? 'campnesia_session=$credential' : 'Bearer $credential',
          );
        if (origin != null) request.headers.set('Origin', origin);
        if (body != null) {
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(body));
        }
        final response = await request.close();
        return (
          status: response.statusCode,
          body:
              jsonDecode(await utf8.decoder.bind(response).join())
                  as Map<String, dynamic>,
        );
      }

      expect((await call('orders')).status, 401);
      expect(
        (await call('profile', method: 'POST', body: {'name': 'Spoof'})).status,
        401,
      );
      expect(
        (await call(
          'orders',
          credential: token,
          origin: 'https://untrusted.example',
        )).status,
        403,
      );
      final invalidProfile = await call(
        'profile',
        method: 'POST',
        credential: token,
        body: {'name': '', 'phone': 'bad'},
      );
      expect(invalidProfile.status, 422);
      expect(
        (invalidProfile.body['errors'] as Map).keys,
        containsAll(['name', 'phone']),
      );
      final updated = await call(
        'profile',
        method: 'POST',
        credential: token,
        cookie: true,
        body: {
          'name': ' Ayu Pendaki ',
          'phone': '+62 812-9999-8888',
          'id': other['id'],
          'email': 'hijack@example.test',
        },
      );
      expect(updated.status, 200);
      expect((updated.body['user'] as Map)['name'], 'Ayu Pendaki');
      expect((updated.body['user'] as Map)['email'], 'ayu@example.test');
      expect(
        (await call('session', credential: token)).body['user'],
        updated.body['user'],
      );
      final start = DateTime.now().toUtc().add(const Duration(days: 5));
      String date(DateTime d) => d.toIso8601String().substring(0, 10);
      final body = <String, dynamic>{
        'request_key': 'test-request-00000001',
        'user_id': other['id'],
        'status': 'Selesai',
        'total_rent': 1,
        'dp_amount': 999999,
        'items': [
          {
            'product_id': 1,
            'quantity': 2,
            'daily_rate': 75000,
            'start_date': date(start),
            'end_date': date(start.add(const Duration(days: 2))),
          },
          {
            'product_id': 2,
            'quantity': 1,
            'daily_rate': 45000,
            'start_date': date(start),
            'end_date': date(start.add(const Duration(days: 3))),
          },
        ],
      };
      final created = await call(
        'orders',
        method: 'POST',
        credential: token,
        cookie: true,
        body: body,
      );
      expect(created.status, 201);
      final order = created.body['order'] as Map;
      expect(order['user_id'], user['id']);
      expect(order['total_rent'], 435000);
      expect(order['minimum_dp'], 217500);
      expect(order['dp_amount'], 0);
      expect(order['status'], 'Menunggu pemeriksaan admin');
      expect(((order['items'] as List).first as Map)['rental_days'], 2);
      expect(
        (await call(
          'orders',
          method: 'POST',
          credential: token,
          body: body,
        )).body['order'],
        order,
      );
      expect(
        ((await call('orders', credential: token)).body['orders'] as List)
            .length,
        1,
      );
      expect(
        (await call('orders', credential: otherToken)).body['orders'],
        isEmpty,
      );
      final badItems = [(body['items'] as List).first as Map<String, dynamic>];
      expect(
        (await call(
          'orders',
          method: 'POST',
          credential: token,
          body: {
            ...body,
            'items': [
              {...badItems.first, 'quantity': 3},
            ],
          },
        )).status,
        409,
      );
      for (final invalid in [
        {...badItems.first, 'quantity': 0},
        {...badItems.first, 'quantity': 9},
        {...badItems.first, 'start_date': '2000-01-01'},
        {...badItems.first, 'start_date': '2026-02-31'},
        {
          ...badItems.first,
          'end_date': date(start.subtract(const Duration(days: 1))),
        },
      ]) {
        expect(
          (await call(
            'orders',
            method: 'POST',
            credential: token,
            body: {
              'request_key': 'invalid-request-00001',
              'items': [invalid],
            },
          )).status,
          422,
        );
      }
      expect(
        (await call(
          'orders',
          method: 'POST',
          credential: token,
          body: {
            'request_key': 'new-request-00000001',
            'items': [
              {...badItems.first, 'daily_rate': 1},
            ],
          },
        )).status,
        409,
      );
      await server.close(force: true);
      db.close();
      closed = true;
      db = AuthDatabase(path, passwordIterations: 1000);
      closed = false;
      expect(
        RentalStore(db.database).list(user['id'] as int).single['id'],
        order['id'],
      );
      expect(
        (await db.login('ayu@example.test', 'Camping2026!'))['name'],
        'Ayu Pendaki',
      );
      expect(
        (await db.login('budi@example.test', 'Camping2026!'))['name'],
        'Ayu',
      );
    },
  );
}
