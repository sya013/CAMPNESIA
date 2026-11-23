import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/auth_repository.dart';

const _user = {
  'id': 9,
  'name': 'Ayu',
  'email': 'ayu@example.test',
  'phone': '081234567890',
};

class _Store implements SessionTokenStore {
  String? token;
  int clears = 0;
  final writes = <String>[];
  final clearStarted = Completer<void>();
  Completer<void>? nextClearStarted;
  Completer<void>? clearGate;
  bool failClear = false;

  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    writes.add(value);
    token = value;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (!clearStarted.isCompleted) clearStarted.complete();
    nextClearStarted?.complete();
    nextClearStarted = null;
    await clearGate?.future;
    if (failClear) throw StateError('test storage failure');
    token = null;
  }
}

class _Pending {
  _Pending(this.request);
  final http.Request request;
  final response = Completer<http.Response>();
  void reply(String body, int status) =>
      response.complete(http.Response(body, status));
}

class _Harness {
  _Harness({bool cookies = false}) {
    client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        if (rejectLogin) return http.Response('', 401);
        logins++;
        if (logins == 2) secondLogin.complete();
        return http.Response(jsonEncode({
          'data': {'user': _user, 'token': 'test-session-$logins'}
        }), 200);
      }
      if (request.url.path.endsWith('/logout')) return http.Response('', 204);
      final pending = _Pending(request);
      protectedRequests++;
      requests.add(pending);
      return pending.response.future;
    });
    repo = ApiAuthRepository(
        baseUri: Uri.parse('http://example.test/api/v1/'),
        client: client, tokenStore: store, useCookies: cookies);
    auth = AuthController(repo);
    iterator = StreamIterator(requests.stream);
    addTearDown(() async {
      auth.dispose();
      client.close();
      await iterator.cancel();
      await requests.close();
    });
  }

  final store = _Store();
  final requests = StreamController<_Pending>();
  final secondLogin = Completer<void>();
  late final StreamIterator<_Pending> iterator;
  late final http.Client client;
  late final ApiAuthRepository repo;
  late final AuthController auth;
  int logins = 0;
  int protectedRequests = 0;
  bool rejectLogin = false;
  Future<void> login() => auth.signIn('ayu@example.test', 'test-only');
  Future<_Pending> next() async {
    expect(await iterator.moveNext(), isTrue);
    return iterator.current;
  }
}

final _unauthorized = throwsA(isA<AuthFailure>()
    .having((error) => error.statusCode, 'status', 401));

void main() {
  test('Failed cleanup can be explicitly retried once concurrently, keeping 401',
      () async {
    final h = _Harness();
    await h.login();
    var expiries = 0;
    h.repo.sessionExpiry.addListener(() => expiries++);
    h.store.failClear = true;
    final request = expectLater(h.repo.loadOrders(), _unauthorized);
    (await h.next()).reply('Unauthorized', 401);
    await request;
    expect(h.auth.sessionCleanupPending, isTrue);
    await expectLater(h.auth.retrySessionCleanup(), _unauthorized);
    expect(h.store.clears, 2);
    expect(expiries, 1);

    h.store.failClear = false;
    h.store.clearGate = Completer<void>();
    final started = h.store.nextClearStarted = Completer<void>();
    final retry = h.repo.retrySessionCleanup();
    expect(identical(retry, h.repo.retrySessionCleanup()), isTrue);
    await started.future;
    expect(h.store.clears, 3);
    h.store.clearGate!.complete();
    await retry;
    expect(h.auth.sessionCleanupPending, isFalse);
    expect(h.store.token, isNull);
    expect(expiries, 1);
    expect(h.protectedRequests, 1);
  });

  test('Cleanup retry in flight cannot erase a later login or trigger expiry again',
      () async {
    final h = _Harness();
    await h.login();
    h.store.failClear = true;
    final request = expectLater(h.repo.loadOrders(), _unauthorized);
    (await h.next()).reply('', 401);
    await request;
    h.store.failClear = false;
    h.store.clearGate = Completer<void>();
    final started = h.store.nextClearStarted = Completer<void>();
    final retry = h.auth.retrySessionCleanup();
    await started.future;
    final login = h.login();
    await h.secondLogin.future;
    h.store.clearGate!.complete();
    await Future.wait([retry, login]);
    final revision = h.auth.sessionRevision;
    await h.auth.retrySessionCleanup();
    expect(h.store.clears, 2);
    expect(h.store.token, 'test-session-2');
    expect(h.auth.isSignedIn, isTrue);
    expect(h.auth.expiredSessionGeneration, isNull);
    expect(h.auth.sessionRevision, revision);
    expect(h.auth.sessionCleanupPending, isFalse);
  });

  test('Concurrent JSON and multipart 401 share cleanup before a new login write',
      () async {
    final h = _Harness();
    await h.login();
    final generation = h.repo.sessionGeneration;
    var expiries = 0;
    h.repo.sessionExpiry.addListener(() => expiries++);
    h.store.clearGate = Completer<void>();
    final checked = [
      expectLater(h.repo.loadOrders(), _unauthorized),
      expectLater(h.repo.loadOrder('1'), _unauthorized),
      expectLater(h.repo.submitPayment('1', 100, Uint8List.fromList([1, 2]),
          'proof.png', 'same-payment-key'), _unauthorized),
    ];
    final pending = [await h.next(), await h.next(), await h.next()];
    expect(pending.last.request.headers['content-type'],
        startsWith('multipart/form-data;'));
    expect(pending.last.request.body, contains('same-payment-key'));
    pending[0].reply('{"message":"Sesi berakhir."}', 401);
    pending[1].reply('{broken', 401);
    pending[2].reply('<html>Unauthorized</html>', 401);
    await h.store.clearStarted.future;
    expect(h.auth.isSignedIn, isFalse);
    expect(h.repo.sessionGeneration, greaterThan(generation));
    expect(expiries, 1);
    expect(h.store.clears, 1);
    expect(h.protectedRequests, 3); // No upload or checkout retry.

    final login = h.login();
    await h.secondLogin.future;
    expect(h.store.writes, ['test-session-1']);
    h.store.clearGate!.complete();
    await Future.wait([...checked, login]);
    expect(h.store.token, 'test-session-2');
    expect(h.auth.user?.id, 9);
    expect(expiries, 1);
    expect(h.store.clears, 1);
  });

  for (final cookies in [false, true]) {
    test('Old JSON and upload 401 cannot expire a new same-user session '
        '(cookies=$cookies)', () async {
      final h = _Harness(cookies: cookies);
      await h.login();
      final generation = h.repo.sessionGeneration;
      var expiries = 0;
      h.repo.sessionExpiry.addListener(() => expiries++);
      var progress = 0;
      final checked = [
        expectLater(h.repo.loadOrders(), _unauthorized),
        expectLater(h.repo.submitPayment('1', 100, Uint8List.fromList([1]),
            'proof.png', 'upload-key',
            onProgress: (sent, total) => progress = sent), _unauthorized),
      ];
      final old = [await h.next(), await h.next()];
      expect(progress, greaterThan(0));
      await h.login();
      expect(h.repo.sessionGeneration, greaterThan(generation));
      old[0].reply('Unauthorized', 401);
      old[1].reply('[]', 401);
      await Future.wait(checked);
      expect(h.auth.isSignedIn, isTrue);
      expect(expiries, 0);
      expect(h.store.clears, 0);
      expect(h.store.token, cookies ? isNull : 'test-session-2');

      final current = expectLater(h.repo.loadOrders(), _unauthorized);
      final request = await h.next();
      expect(request.request.headers['authorization'],
          cookies ? isNull : 'Bearer test-session-2');
      request.reply('', 401);
      await current;
      expect(expiries, 1);
      expect(h.auth.isSignedIn, isFalse);
      expect(h.store.clears, cookies ? 0 : 1);
    });
  }

  test('Late successful profile response cannot restore expired controller state',
      () async {
    final h = _Harness();
    await h.login();
    final profile = expectLater(h.auth.updateProfile(
        const ProfileInput(name: 'Updated', phone: '081234567890')),
        throwsA(isA<AuthFailure>()));
    final old = await h.next();
    final expired = expectLater(h.repo.loadOrders(), _unauthorized);
    (await h.next()).reply('', 401);
    await expired;
    old.reply(jsonEncode({'user': {..._user, 'name': 'Updated'}}), 200);
    await profile;
    expect(h.auth.user, isNull);
  });

  test('Cleanup failure preserves 401 and allows a later login to persist',
      () async {
    final h = _Harness();
    await h.login();
    h.store.failClear = true;
    final checked = expectLater(h.repo.loadOrders(), _unauthorized);
    (await h.next()).reply('Unauthorized', 401);
    await checked;
    expect(h.auth.isSignedIn, isFalse);
    await h.login();
    expect(h.auth.isSignedIn, isTrue);
    expect(h.store.token, 'test-session-2');
    expect(h.store.clears, 1);
  });

  test('Login and registration rejection do not expire the current session',
      () async {
    final h = _Harness();
    await h.login();
    final registration = expectLater(h.repo.register(const RegistrationInput(
        name: 'Test', email: 'test@example.test', phone: '081234567890',
        password: 'test-only', confirmation: 'test-only')), _unauthorized);
    (await h.next()).reply('', 401);
    await registration;
    expect(h.auth.isSignedIn, isTrue);
    expect(h.store.clears, 0);
    h.rejectLogin = true;
    await expectLater(h.login(), _unauthorized);
    expect(h.auth.isSignedIn, isTrue);
    expect(h.store.clears, 0);
  });

  test('Restore and logout advance generation; expired restore initializes once',
      () async {
    final h = _Harness();
    h.store.token = 'test-restored-session';
    final before = h.repo.sessionGeneration;
    final initializing = h.auth.initialize();
    final restore = await h.next();
    expect(h.repo.sessionGeneration, greaterThan(before));
    restore.reply('Unauthorized', 401);
    await initializing;
    expect(h.auth.initialized, isTrue);
    expect(h.auth.isSignedIn, isFalse);
    expect(h.store.clears, 1);
    await h.auth.initialize();
    expect(h.protectedRequests, 1);
    await h.login();
    final signedIn = h.repo.sessionGeneration;
    await h.auth.signOut();
    expect(h.repo.sessionGeneration, greaterThan(signedIn));
    expect(h.store.token, isNull);
    expect(h.auth.isSignedIn, isFalse);
  });

  test('Stale paginated success cannot request another page with a new session',
      () async {
    final h = _Harness();
    await h.login();
    final checked = expectLater(h.repo.loadOrders(), throwsA(isA<AuthFailure>()));
    final firstPage = await h.next();
    await h.login();
    firstPage.reply(jsonEncode({
      'data': [], 'meta': {'last_page': 2}
    }), 200);
    await checked;
    expect(h.protectedRequests, 1);
    expect(h.auth.isSignedIn, isTrue);
  });
}
