import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/screens/init_screen.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:provider/provider.dart';

import 'support/app_fonts.dart';

const _user = {
  'id': 9, 'name': 'Ayu', 'email': 'ayu@example.test', 'phone': '0812',
};
const _newUser = {
  'id': 10, 'name': 'Bima', 'email': 'bima@example.test', 'phone': '0813',
};

class _Store implements SessionTokenStore {
  String? token = 'fixture-saved-session';
  int reads = 0, writes = 0, clears = 0;
  @override
  Future<String?> read() async { reads++; return token; }
  @override
  Future<void> write(String value) async { writes++; token = value; }
  @override
  Future<void> clear() async { clears++; token = null; }
}

class _Pending {
  _Pending(this.request);
  final http.Request request;
  final response = Completer<http.Response>();
  void offline() => response.completeError(http.ClientException('Test offline'));
  void reply(String body, int status) =>
      response.complete(http.Response(body, status));
  void success() => reply(jsonEncode({'user': _user}), 200);
}

class _Harness {
  _Harness({bool cookies = false}) {
    client = MockClient((request) async {
      if (request.url.path.endsWith('/login')) {
        return http.Response(jsonEncode({
          'data': {'user': _newUser, 'token': 'fixture-new-session'}
        }), 200);
      }
      if (request.url.path.endsWith('/logout')) return http.Response('', 204);
      expect(request.url.path, '/api/v1/user');
      restores++;
      final pending = _Pending(request);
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
      // StreamIterator subscribes only on moveNext; unused streams need a
      // subscription cancellation too before close() can complete.
      final unusedSubscription = requests.hasListener
          ? null
          : requests.stream.listen((_) {});
      await iterator.cancel();
      await unusedSubscription?.cancel();
      await requests.close();
    });
  }
  final store = _Store();
  final requests = StreamController<_Pending>();
  late final StreamIterator<_Pending> iterator;
  late final http.Client client;
  late final ApiAuthRepository repo;
  late final AuthController auth;
  int restores = 0;
  Future<_Pending> next() async {
    expect(await iterator.moveNext(), isTrue);
    return iterator.current;
  }
  Future<void> openOffline() async {
    final opening = auth.initialize();
    (await next()).offline();
    await opening;
  }
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('Restore button requires a new tap after failure and opens the app on success',
      (tester) async {
    final h = _Harness();
    await h.openOffline();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: h.auth,
      child: MaterialApp(
        initialRoute: SignInScreen.routeName,
        routes: {
          SignInScreen.routeName: (_) => const SignInScreen(),
          InitScreen.routeName: (_) => const Scaffold(body: Text('Restored home')),
        },
      ),
    ));
    await tester.pumpAndSettle();
    final retry = find.text('Coba pulihkan sesi');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.tap(retry);
    final first = await h.next();
    await tester.pump();
    expect(h.restores, 2);
    expect(find.text('Memulihkan sesi...'), findsOneWidget);
    first.reply('', 503);
    await tester.pumpAndSettle();
    expect(find.text('Coba pulihkan sesi'), findsOneWidget);
    expect(find.text('Restored home'), findsNothing);
    expect(h.restores, 2);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    (await h.next()).success();
    await tester.pumpAndSettle();
    expect(find.text('Restored home'), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);
    expect(h.restores, 3);
    expect(h.store.clears, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('Offline startup keeps the saved session and does not retry on initialize',
      () async {
    final h = _Harness();
    await h.openOffline();
    expect(h.auth.initialized, isTrue);
    expect(h.auth.isSignedIn, isFalse);
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.network);
    expect(h.auth.canRetrySessionRestore, isTrue);
    expect(h.auth.isRestoringSession, isFalse);
    expect(h.store.token, 'fixture-saved-session');
    expect(h.store.clears, 0);
    expect(h.store.writes, 0);
    expect(h.auth.expiredSessionGeneration, isNull);
    await h.auth.initialize();
    await h.auth.initialize();
    expect(h.restores, 1);
    expect(h.store.reads, 1);
  });

  test('Explicit retry succeeds and shares one request with concurrent callers',
      () async {
    final h = _Harness();
    await h.openOffline();
    final first = h.auth.retrySessionRestore();
    final second = h.auth.retrySessionRestore();
    expect(identical(first, second), isTrue);
    expect(identical(first, h.auth.initialize()), isTrue);
    expect(h.auth.isRestoringSession, isTrue);
    expect(h.auth.canRetrySessionRestore, isFalse);
    final pending = await h.next();
    expect(pending.request.headers['authorization'], 'Bearer fixture-saved-session');
    pending.success();
    await Future.wait([first, second]);
    expect(h.restores, 2);
    expect(h.store.reads, 2);
    expect(h.store.clears, 0);
    expect(h.store.writes, 0);
    expect(h.auth.user?.id, 9);
    expect(h.auth.restoreFailure, isNull);
    expect(h.auth.startupNotice, isNull);
    expect(h.auth.canRetrySessionRestore, isFalse);
    await h.auth.retrySessionRestore();
    expect(h.restores, 2);
  });

  test('Failed retry distinguishes server error and waits for another explicit call',
      () async {
    final h = _Harness();
    await h.openOffline();
    final retry = h.auth.retrySessionRestore();
    (await h.next()).reply('<html>Service unavailable</html>', 503);
    await retry;
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.server);
    expect(h.auth.restoreFailure?.statusCode, 503);
    expect(h.auth.canRetrySessionRestore, isTrue);
    expect(h.auth.isRestoringSession, isFalse);
    expect(h.auth.isSignedIn, isFalse);
    await h.auth.initialize();
    expect(h.restores, 2);
    expect(h.store.token, 'fixture-saved-session');
    expect(h.store.clears, 0);
    final next = h.auth.retrySessionRestore();
    (await h.next()).offline();
    await next;
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.network);
    expect(h.auth.canRetrySessionRestore, isTrue);
    expect(h.restores, 3);
  });

  test('Timeout is retryable without clearing the stored session', () async {
    final h = _Harness();
    final opening = h.auth.initialize();
    (await h.next()).response.completeError(TimeoutException('Test timeout'));
    await opening;
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.network);
    expect(h.auth.canRetrySessionRestore, isTrue);
    expect(h.store.clears, 0);
  });

  test('Malformed success is a response error, not an offline or invalid session',
      () async {
    final h = _Harness();
    final opening = h.auth.initialize();
    (await h.next()).reply('{broken', 200);
    await opening;
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.response);
    expect(h.auth.canRetrySessionRestore, isFalse);
    await h.auth.retrySessionRestore();
    expect(h.restores, 1);
    expect(h.store.token, 'fixture-saved-session');
    expect(h.store.clears, 0);
  });

  test('401 during retry keeps expiry semantics and disables restore retry',
      () async {
    final h = _Harness();
    await h.openOffline();
    var expiries = 0;
    h.repo.sessionExpiry.addListener(() => expiries++);
    final retry = h.auth.retrySessionRestore();
    (await h.next()).reply('Unauthorized', 401);
    await retry;
    expect(h.auth.restoreFailure?.kind, AuthFailureKind.invalidSession);
    expect(h.auth.restoreFailure?.statusCode, 401);
    expect(h.auth.canRetrySessionRestore, isFalse);
    expect(h.auth.isRestoringSession, isFalse);
    expect(h.store.token, isNull);
    expect(h.store.clears, 1);
    expect(expiries, 1);
    await h.auth.retrySessionRestore();
    expect(h.restores, 2);
  });

  test('No saved native session finishes without a request or retry', () async {
    final h = _Harness();
    h.store.token = null;
    await h.auth.initialize();
    expect(h.auth.initialized, isTrue);
    expect(h.auth.restoreFailure, isNull);
    expect(h.auth.canRetrySessionRestore, isFalse);
    await h.auth.retrySessionRestore();
    expect(h.restores, 0);
    expect(h.store.clears, 0);
  });

  test('Cookie session retries offline restore without token storage access',
      () async {
    final h = _Harness(cookies: true);
    await h.openOffline();
    final retry = h.auth.retrySessionRestore();
    final pending = await h.next();
    expect(pending.request.headers.containsKey('authorization'), isFalse);
    pending.success();
    await retry;
    expect(h.auth.user?.id, 9);
    expect(h.store.reads, 0);
    expect(h.store.writes, 0);
    expect(h.store.clears, 0);
  });

  for (final outcome in ['success', '401', 'server', 'offline']) {
    test('Old restore $outcome cannot overwrite a new login', () async {
      final h = _Harness();
      await h.openOffline();
      final retry = h.auth.retrySessionRestore();
      final old = await h.next();
      await h.auth.signIn('bima@example.test', 'test-only');
      final revision = h.auth.sessionRevision;
      switch (outcome) {
        case 'success': old.success(); break;
        case '401': old.reply('Unauthorized', 401); break;
        case 'server': old.reply('', 503); break;
        case 'offline': old.offline(); break;
      }
      await retry;
      expect(h.auth.user?.id, 10);
      expect(h.auth.sessionRevision, revision);
      expect(h.auth.startupNotice, isNull);
      expect(h.auth.restoreFailure, isNull);
      expect(h.auth.expiredSessionGeneration, isNull);
      expect(h.auth.canRetrySessionRestore, isFalse);
      expect(h.store.token, 'fixture-new-session');
      expect(h.store.clears, 0);
    });
  }

  for (final status in [200, 401]) {
    test('Initial restore $status cannot undo a later logout', () async {
      final h = _Harness();
      final opening = h.auth.initialize();
      final old = await h.next();
      await h.auth.signOut();
      final revision = h.auth.sessionRevision;
      old.reply(jsonEncode({'user': _user}), status);
      await opening;
      expect(h.auth.user, isNull);
      expect(h.auth.initialized, isTrue);
      expect(h.auth.sessionRevision, revision);
      expect(h.auth.restoreFailure, isNull);
      expect(h.auth.canRetrySessionRestore, isFalse);
      expect(h.store.token, isNull);
      expect(h.store.clears, 1);
    });
  }

  test('Repository restore callers share one attempt in the same generation',
      () async {
    final h = _Harness();
    final first = h.repo.restoreSession();
    final second = h.repo.restoreSession();
    expect(identical(first, second), isTrue);
    (await h.next()).success();
    expect((await first)?.id, 9);
    expect((await second)?.id, 9);
    expect(h.restores, 1);
    expect(h.store.reads, 1);
  });

  test('A newer repository generation invalidates the controller restore result',
      () async {
    final h = _Harness();
    final opening = h.auth.initialize();
    final old = await h.next();
    await h.repo.signIn('bima@example.test', 'test-only');
    old.success();
    await opening;
    expect(h.auth.user, isNull);
    expect(h.auth.restoreFailure, isNull);
    expect(h.store.token, 'fixture-new-session');
    expect(h.store.clears, 0);
  });
}
