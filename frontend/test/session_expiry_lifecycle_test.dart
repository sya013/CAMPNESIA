import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/main.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:provider/provider.dart';

import 'support/app_fonts.dart';

const _user = AuthUser(id: 9, name: 'Ayu', email: 'ayu@example.test', phone: '0812');

class _ExpirySignal extends ChangeNotifier {
  int listeners = 0;
  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }
  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
  void emit() => notifyListeners();
}

class _Repository implements AuthRepository, ProfileRepository, SessionLifecycle {
  final signal = _ExpirySignal();
  int generation = 0;
  int restores = 0;
  Completer<AuthUser?>? restoring;
  Completer<AuthUser>? loggingIn, updating;
  Completer<void>? loggingOut;
  bool pending = false;
  @override
  bool get isDemo => false;
  @override
  int get sessionGeneration => generation;
  @override
  Listenable get sessionExpiry => signal;
  @override
  bool get sessionCleanupPending => pending;
  @override
  Future<void> retrySessionCleanup() async { pending = false; }
  void expire() {
    generation++;
    pending = true;
    signal.emit();
  }
  @override
  Future<AuthUser?> restoreSession() async {
    restores++;
    generation++;
    return restoring == null ? null : await restoring!.future;
  }
  @override
  Future<AuthUser> signIn(String email, String password) async {
    generation++;
    return loggingIn == null ? _user : await loggingIn!.future;
  }
  @override
  Future<AuthUser> updateProfile(ProfileInput input) => updating!.future;
  @override
  Future<AuthUser> register(RegistrationInput input) async => _user;
  @override
  Future<void> signOut() async {
    generation++;
    await loggingOut?.future;
  }
}

class _TrackedAuth extends AuthController {
  _TrackedAuth(super.repository);
  int listeners = 0;
  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }
  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}

class _Catalog extends ProductApiService {
  @override
  Future<List<Product>> fetchProducts() async => [];
}

Widget _app(AuthController auth) => AppSessionScope(
    auth: auth, productApiService: _Catalog(), initialProducts: const []);

void main() {
  setUpAll(loadAppFonts);

  test('Initialize is shared and late restoration is ignored after disposal', () async {
    final repo = _Repository()..restoring = Completer<AuthUser?>();
    final auth = AuthController(repo);
    var notifications = 0;
    auth.addListener(() => notifications++);
    final first = auth.initialize();
    final second = auth.initialize();
    expect(identical(first, second), isTrue);
    expect(repo.restores, 1);
    expect(repo.signal.listeners, 1);
    auth.dispose();
    expect(repo.signal.listeners, 0);
    repo.expire();
    repo.restoring!.complete(_user);
    await Future.wait([first, second]);
    expect(notifications, 0);
    expect(auth.user, isNull);
  });

  test('Duplicate expiry notifies once; controller recreation detaches listeners',
      () async {
    final repo = _Repository();
    final first = AuthController(repo);
    await first.initialize();
    await first.signIn('', '');
    first.dispose();
    expect(repo.signal.listeners, 0);
    final second = AuthController(repo);
    addTearDown(second.dispose);
    await second.initialize();
    await second.signIn('', '');
    var notifications = 0;
    second.addListener(() => notifications++);
    repo.expire();
    final revision = second.sessionRevision;
    repo.signal.emit();
    await second.retrySessionCleanup();
    expect(repo.signal.listeners, 1);
    expect(notifications, 1);
    expect(second.sessionRevision, revision);
    expect(second.user, isNull);
  });

  test('Old profile completion cannot release the busy lock of a new login',
      () async {
    final repo = _Repository()..updating = Completer<AuthUser>();
    final auth = AuthController(repo);
    addTearDown(auth.dispose);
    await auth.initialize();
    await auth.signIn('', '');
    final profile = expectLater(auth.updateProfile(
        const ProfileInput(name: 'Old', phone: '0812')),
        throwsA(isA<AuthFailure>()));
    repo.expire();
    repo.loggingIn = Completer<AuthUser>();
    final login = auth.signIn('', '');
    repo.updating!.complete(_user);
    await profile;
    await expectLater(auth.signIn('', ''), throwsA(isA<AuthFailure>()));
    repo.loggingIn!.complete(_user);
    await login;
    expect(auth.user, same(_user));
    expect(auth.expiredSessionGeneration, isNull);
  });

  test('Session revision clears same-user cart even if the guest update was skipped',
      () async {
    final repo = _Repository();
    final auth = AuthController(repo);
    final state = GlobalState(initialProducts: demoProducts);
    addTearDown(auth.dispose);
    addTearDown(state.dispose);
    await auth.initialize();
    await auth.signIn('', '');
    state.setSessionUser(auth.user, sessionRevision: auth.sessionRevision);
    final start = DateTime.now().add(const Duration(days: 7));
    state.addToCart(product: demoProducts.first, quantity: 1,
        startDate: start, endDate: start.add(const Duration(days: 1)));
    repo.expire();
    await auth.signIn('', '');
    state.setSessionUser(auth.user, sessionRevision: auth.sessionRevision);
    expect(state.userId, _user.id);
    expect(state.carts, isEmpty);
    expect(state.orders, isEmpty);
  });

  test('Late logout never reports success or clears a new login', () async {
    final repo = _Repository()..loggingOut = Completer<void>();
    final auth = AuthController(repo);
    addTearDown(auth.dispose);
    await auth.initialize();
    await auth.signIn('', '');
    final logout = expectLater(auth.signOut(), throwsA(isA<AuthFailure>()));
    repo.expire();
    await auth.signIn('', '');
    repo.loggingOut!.complete();
    await logout;
    expect(auth.user, same(_user));
    expect(auth.expiredSessionGeneration, isNull);
  });

  testWidgets('Expiry removes direct routes and dialogs once; retry keeps the route',
      (tester) async {
    final repo = _Repository();
    final auth = _TrackedAuth(repo);
    await auth.initialize();
    await auth.signIn('', '');
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Private payment route')))));
    await tester.pumpAndSettle();
    unawaited(showDialog<void>(context: tester.element(find.text('Private payment route')),
        builder: (_) => const AlertDialog(content: Text('Private dialog'))));
    await tester.pumpAndSettle();
    repo.expire();
    repo.signal.emit();
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Private payment route'), findsNothing);
    expect(find.text('Private dialog'), findsNothing);
    expect(navigator.canPop(), isFalse);
    final route = ModalRoute.of(tester.element(find.byType(SignInScreen)));
    final state = tester.element(find.byType(SignInScreen)).read<GlobalState>();
    expect(state.userId, 0);
    await auth.retrySessionCleanup();
    repo.signal.emit();
    await tester.pumpAndSettle();
    expect(ModalRoute.of(tester.element(find.byType(SignInScreen))), same(route));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(auth.listeners, 0);
    auth.dispose();
    expect(repo.signal.listeners, 0);
  });

  testWidgets('Scheduled expiry redirect is cancelled when a new login starts',
      (tester) async {
    final repo = _Repository();
    final auth = _TrackedAuth(repo);
    await auth.initialize();
    await auth.signIn('', '');
    await tester.pumpWidget(_app(auth));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('New login destination')))));
    await tester.pumpAndSettle();
    repo.expire();
    repo.loggingIn = Completer<AuthUser>();
    final login = auth.signIn('', '');
    await tester.pump();
    expect(find.text('New login destination'), findsOneWidget);
    repo.loggingIn!.complete(_user);
    await login;
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isTrue);
    expect(find.text('New login destination'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(auth.listeners, 0);
    auth.dispose();
  });

  testWidgets('Replacing the auth provider detaches the old navigation listener',
      (tester) async {
    final oldRepo = _Repository();
    final old = _TrackedAuth(oldRepo);
    final current = _TrackedAuth(_Repository());
    await old.initialize();
    await current.initialize();
    await tester.pumpWidget(_app(old));
    await tester.pumpAndSettle();
    final listeners = old.listeners;
    await tester.pumpWidget(_app(old));
    await tester.pumpAndSettle();
    expect(old.listeners, listeners);
    await tester.pumpWidget(_app(current));
    await tester.pumpAndSettle();
    expect(old.listeners, 0);
    oldRepo.expire();
    await tester.pumpAndSettle();
    expect(current.expiredSessionGeneration, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(current.listeners, 0);
    old.dispose();
    current.dispose();
  });
}
