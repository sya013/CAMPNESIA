import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'support/app_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/constants.dart';
import 'package:shop_app/main.dart';
import 'package:shop_app/models/Product.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/helper/product_api_service.dart';
import 'package:shop_app/models/product_availability.dart';
import 'package:shop_app/screens/init_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/auth/components/auth_field.dart';
import 'package:shop_app/screens/auth/components/auth_submit_button.dart';
import 'package:shop_app/screens/home/home_screen.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:shop_app/screens/sign_up/sign_up_screen.dart';
import 'package:shop_app/screens/splash/splash_screen.dart';

import 'support/auth_test_support.dart';

class FixtureCatalog extends ProductApiService {
  @override
  Future<List<Product>> fetchProducts() async => List<Product>.of(demoProducts);
  @override
  Future<List<Product>> fetchAvailableProducts(
          DateTime start, DateTime end) async =>
      demoProducts.where((product) => product.stock > 0).toList();
  @override
  Future<Set<DateTime>> fetchUnavailableDates(
          int productId, DateTime first, DateTime last) async =>
      {};
  @override
  Future<ProductAvailability> fetchAvailability(
      int productId, DateTime start, DateTime end) async {
    final stock =
        demoProducts.firstWhere((product) => product.id == productId).stock;
    return ProductAvailability(
        productId: productId,
        start: start,
        end: end,
        minimum: stock,
        days: {
          for (var date = start;
              !date.isAfter(end);
              date = DateTime(date.year, date.month, date.day + 1))
            date: stock,
        });
  }
}

Future<AuthController> pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String initialRoute = '/',
  double textScale = 1,
  AuthController? auth,
  ProductApiService? productApi,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.binding.platformDispatcher.defaultRouteNameTestValue = initialRoute;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.binding.platformDispatcher.clearDefaultRouteNameTestValue();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final session = auth ?? await testAuth();
  if (auth == null) addTearDown(session.dispose);
  await tester.pumpWidget(AppSessionScope(
      auth: session,
      productApiService: productApi ?? FixtureCatalog(),
      initialProducts: demoProducts));
  await tester.pumpAndSettle();
  return session;
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder submit(String text) => find.widgetWithText(ElevatedButton, text);

Finder field(String label) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is AuthField && widget.label == label,
      ),
      matching: find.byType(TextFormField),
    );

Future<void> enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), value);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    final previous = HttpOverrides.current;
    final fixture = await rootBundle.load('assets/images/splash_1.png');
    HttpOverrides.global = ImageHttpOverrides(fixture.buffer.asUint8List());
    addTearDown(() => HttpOverrides.global = previous);
  });
  setUpAll(() async {
    // Use the shipped fonts so wrapping is checked against real font metrics.
    await loadAppFonts();
  });

  testWidgets('Splash opens Login; back returns to Splash', (tester) async {
    await pumpApp(tester);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    await tapVisible(tester, submit('Masuk'));
    expect(find.byType(SignInScreen), findsOneWidget);
    for (final label in ['Email', 'Kata sandi']) {
      final editable = tester.widget<EditableText>(find.descendant(
          of: field(label), matching: find.byType(EditableText)));
      expect(editable.style.fontFamily, 'Lato');
    }
    expect(
        DefaultTextStyle.of(tester.element(find.descendant(
                of: find.byType(AuthSubmitButton),
                matching: find.text('Masuk'))))
            .style
            .fontFamily,
        'Lato');
    await tapVisible(tester, find.text('Kembali'));
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('Splash opens Register; back returns to Splash', (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('Daftar akun baru'));
    expect(find.byType(SignUpScreen), findsOneWidget);
    await tapVisible(tester, find.text('Kembali'));
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('Login and Register switch without stacking duplicate pages',
      (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, submit('Masuk'));
    await enterField(tester, 'Email', 'pendaki+trip@example.co.id');
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, find.text('Daftar akun'));
      expect(find.byType(SignUpScreen), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Masuk'));
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(SignInScreen, skipOffstage: false), findsOneWidget);
      expect(find.byType(SignUpScreen, skipOffstage: false), findsNothing);
      expect(
        tester.widget<TextFormField>(field('Email')).controller!.text,
        'pendaki+trip@example.co.id',
      );
    }
    await tapVisible(tester, find.text('Kembali'));
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('Register opened from Splash can open and return from Login',
      (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('Daftar akun baru'));
    await enterField(tester, 'Nama lengkap', 'Ayu');
    await tapVisible(tester, find.widgetWithText(TextButton, 'Masuk'));
    expect(find.byType(SignInScreen), findsOneWidget);
    await tapVisible(tester, find.text('Daftar akun'));
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byType(SignInScreen, skipOffstage: false), findsNothing);
    expect(
      tester.widget<TextFormField>(field('Nama lengkap')).controller!.text,
      'Ayu',
    );
    await tapVisible(tester, find.text('Kembali'));
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  for (final route in [SignInScreen.routeName, SignUpScreen.routeName]) {
    testWidgets('Direct $route link returns to Splash', (tester) async {
      await pumpApp(tester, initialRoute: route);
      expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
      expect(
        find.byType(
          route == SignInScreen.routeName ? SignInScreen : SignUpScreen,
        ),
        findsOneWidget,
      );
      await tapVisible(tester, find.text('Kembali'));
      expect(find.byType(SplashScreen), findsOneWidget);
    });
  }

  testWidgets('System back returns from Register to Login then Splash',
      (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, submit('Masuk'));
    await tapVisible(tester, find.text('Daftar akun'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('Login validates fields and never fakes a successful login',
      (tester) async {
    await pumpApp(tester, initialRoute: SignInScreen.routeName);
    await tapVisible(tester, submit('Masuk'));
    expect(find.text('Email tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Kata sandi tidak boleh kosong.'), findsOneWidget);
    await enterField(tester, 'Email', 'nama@example.com trailing');
    await enterField(tester, 'Kata sandi', '123');
    await tapVisible(tester, submit('Masuk'));
    expect(find.text('Masukkan alamat email yang valid.'), findsOneWidget);
    expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    await enterField(tester, 'Email', ' nama+camp@example.co.id ');
    await enterField(tester, 'Kata sandi', 'perjalanan123');
    await tapVisible(tester, submit('Masuk'));
    expect(
      find.text('Email atau kata sandi tidak sesuai.'),
      findsOneWidget,
    );
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Login password toggles and unsupported recovery stays hidden',
      (tester) async {
    await pumpApp(tester, initialRoute: SignInScreen.routeName);
    await enterField(tester, 'Kata sandi', 'perjalanan123');
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    await tapVisible(tester, find.byTooltip('Tampilkan kata sandi'));
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isFalse,
    );
    await tapVisible(tester, find.byTooltip('Sembunyikan kata sandi'));
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    expect(find.text('Lupa kata sandi?'), findsNothing);
  });

  testWidgets('Register validates all fields and matching passwords',
      (tester) async {
    final preferences = MemoryPreferences();
    final auth = await testAuth(preferences: preferences);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignUpScreen.routeName);
    await tapVisible(tester, submit('Buat akun'));
    for (final message in [
      'Nama lengkap tidak boleh kosong.',
      'Email tidak boleh kosong.',
      'Nomor telepon tidak boleh kosong.',
      'Kata sandi tidak boleh kosong.',
      'Ulangi kata sandi kamu.',
    ]) {
      expect(find.text(message), findsOneWidget);
    }
    await enterField(tester, 'Nama lengkap', 'Ayu Lestari');
    await enterField(tester, 'Email', 'ayu+camp@example.co.id');
    await enterField(tester, 'Nomor telepon', '123abc');
    await enterField(tester, 'Kata sandi', 'perjalanan123');
    await enterField(tester, 'Konfirmasi kata sandi', 'berbeda123');
    await tapVisible(tester, submit('Buat akun'));
    expect(
      find.text('Gunakan nomor Indonesia yang valid, diawali 08 atau +62.'),
      findsOneWidget,
    );
    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
    await enterField(tester, 'Nomor telepon', '+62 812-3456-7890');
    await enterField(tester, 'Konfirmasi kata sandi', 'perjalanan123');
    // Changing the first password must revalidate the confirmation as well.
    await enterField(tester, 'Kata sandi', 'perjalanan456');
    expect(find.text('Konfirmasi kata sandi tidak cocok.'), findsOneWidget);
    await enterField(tester, 'Kata sandi', 'perjalanan123');
    await tapVisible(tester, submit('Buat akun'));
    expect(
      find.text(
        'Pendaftaran tidak tersedia pada konfigurasi ini.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    expect(auth.isSignedIn, isFalse);
    expect(preferences.values, isEmpty);
  });

  test('Registration rejects invalid names, emails, phones and passwords', () {
    expect(AuthValidators.name('   '), isNotNull);
    expect(AuthValidators.name('Ayu'), isNull);
    for (final email in [
      '',
      '   ',
      'ayu',
      'ayu@localhost',
      'ayu@@example.com',
      'ayu@example.com trailing',
      '.ayu@example.com',
      'ayu.@example.com',
      'ayu..camp@example.com',
      'ayu@example..com',
      'ayu@-example.com',
      'ayu@example-.com',
      'ayu@exam_ple.com',
    ]) {
      expect(AuthValidators.email(email), isNotNull, reason: email);
    }
    for (final email in [
      'ayu@example.com',
      ' ayu+camp@example.co.id ',
      'ayu.lestari@camp-store.example.com',
    ]) {
      expect(AuthValidators.email(email), isNull, reason: email);
    }
    for (final phone in ['', '   ', '0812', '0812abc56789', '+628123']) {
      expect(AuthValidators.phone(phone), isNotNull, reason: phone);
    }
    for (final phone in [
      '081234567890',
      '+62 812-3456-7890',
      '6281234567890'
    ]) {
      expect(AuthValidators.phone(phone), isNull, reason: phone);
    }
    expect(AuthValidators.password('        '), isNotNull);
    expect(AuthValidators.password('1234567'), isNotNull);
    expect(AuthValidators.password('camp2026'), isNull);
  });

  testWidgets('Register keyboard submission validates before reporting no API',
      (tester) async {
    await pumpApp(tester, initialRoute: SignUpScreen.routeName);
    await enterField(tester, 'Nama lengkap', '   ');
    await enterField(tester, 'Email', 'ayu@-example.com');
    await enterField(tester, 'Nomor telepon', '0812');
    await enterField(tester, 'Kata sandi', '1234567');
    await enterField(tester, 'Konfirmasi kata sandi', 'different');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    for (final error in [
      'Nama lengkap tidak boleh kosong.',
      'Masukkan alamat email yang valid.',
      'Gunakan nomor Indonesia yang valid, diawali 08 atau +62.',
      'Kata sandi minimal 8 karakter.',
      'Konfirmasi kata sandi tidak cocok.',
    ]) {
      expect(find.text(error), findsOneWidget);
    }
    expect(find.textContaining('Data belum dikirim'), findsNothing);
    await enterField(tester, 'Nama lengkap', 'Ayu Lestari');
    await enterField(tester, 'Email', 'ayu@example.com');
    await enterField(tester, 'Nomor telepon', '081234567890');
    await enterField(tester, 'Kata sandi', 'camp2026');
    await enterField(tester, 'Konfirmasi kata sandi', 'camp2026');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(
      find.text('Pendaftaran tidak tersedia pada konfigurasi ini.'),
      findsOneWidget,
    );
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Register password visibility controls work independently',
      (tester) async {
    await pumpApp(tester, initialRoute: SignUpScreen.routeName);
    await tapVisible(tester, find.byTooltip('Tampilkan kata sandi'));
    var editable = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(editable.elementAt(3).obscureText, isFalse);
    expect(editable.elementAt(4).obscureText, isTrue);
    await tapVisible(tester, find.byTooltip('Tampilkan konfirmasi kata sandi'));
    editable = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(editable.elementAt(3).obscureText, isFalse);
    expect(editable.elementAt(4).obscureText, isFalse);
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 600),
    const Size(1440, 900),
  ]) {
    testWidgets('All auth screens fit $size and buttons remain reachable',
        (tester) async {
      await pumpApp(tester, size: size);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, submit('Masuk'));
      expect(tester.getSize(submit('Masuk')).width, lessThanOrEqualTo(420));
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Daftar akun'));
      await tapVisible(tester, submit('Buat akun'));
      expect(find.text('Nama lengkap tidak boleh kosong.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Kembali'));
      expect(find.byType(SignInScreen), findsOneWidget);
      await tapVisible(tester, find.text('Kembali'));
      await tapVisible(tester, find.text('Daftar akun baru'));
      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Demo login, restart, Profile logout and protected restart',
      (tester) async {
    final preferences = MemoryPreferences();
    final auth = await testAuth(preferences: preferences);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignInScreen.routeName);
    // Fully decode deterministic fixtures before Home's image-loading spinners
    // start. A fixed delay is unreliable when the machine is compiling builds.
    final imageContext = tester.element(find.byType(SignInScreen));
    await tester.runAsync(() async {
      for (final url in {
        for (final product in demoProducts) ...product.images,
        'https://images.unsplash.com/photo-1775626095882-065bb9e59783?auto=format&fit=crop&w=900&q=80',
        'https://images.unsplash.com/photo-1721804979141-fe6c884b690b?auto=format&fit=crop&w=400&h=400&q=80',
      }) {
        await precacheImage(NetworkImage(url), imageContext);
      }
    });
    await enterField(tester, 'Email', DemoAccount.email);
    await enterField(tester, 'Kata sandi', DemoAccount.password);
    expect(tester.widget<TextFormField>(field('Email')).controller!.text,
        DemoAccount.email);
    await tapVisible(tester, submit('Masuk'));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(InitScreen), findsOneWidget);
    expect(find.byType(SignInScreen, skipOffstage: false), findsNothing);
    expect(
      tester.element(find.byType(HomeScreen)).read<GlobalState>().userName,
      DemoAccount.user.name,
    );
    expect(preferences.values, isNotEmpty);

    // Simulate a full app restart using the same platform preference contents.
    await tester.pumpWidget(const SizedBox.shrink());
    final restored = await testAuth(preferences: preferences);
    addTearDown(restored.dispose);
    await pumpApp(tester, auth: restored, initialRoute: SignInScreen.routeName);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Profil'));
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(DemoAccount.user.name), findsOneWidget);
    await tapVisible(tester, find.text('Keluar akun'));
    await tapVisible(tester, find.widgetWithText(TextButton, 'Keluar'));
    expect(restored.isSignedIn, isFalse);
    expect(preferences.values, isEmpty);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
    expect(
      Navigator.of(tester.element(find.byType(SignInScreen))).canPop(),
      isFalse,
    );
    expect(
      tester.element(find.byType(SignInScreen)).read<GlobalState>().userId,
      0,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    final loggedOut = await testAuth(preferences: preferences);
    addTearDown(loggedOut.dispose);
    await pumpApp(tester, auth: loggedOut, initialRoute: HomeScreen.routeName);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Named navigation to protected pages requires a session',
      (tester) async {
    await pumpApp(tester);
    final navigator = Navigator.of(tester.element(find.byType(SplashScreen)));
    for (final route in [HomeScreen.routeName, ProfileScreen.routeName]) {
      navigator.pushNamed(route);
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
      expect(find.byType(ProfileScreen, skipOffstage: false), findsNothing);
      navigator.pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Auth screens keep test credentials and mode labels out of UI',
      (tester) async {
    final preferences = MemoryPreferences();
    final auth = await testAuth(preferences: preferences);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignUpScreen.routeName);
    expect(find.textContaining('Mode demo'), findsNothing);
    expect(find.textContaining(DemoAccount.password), findsNothing);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Masuk'));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.textContaining('Mode demo'), findsNothing);
    expect(find.textContaining(DemoAccount.email), findsNothing);
    expect(find.textContaining(DemoAccount.password), findsNothing);
    expect(auth.isSignedIn, isFalse);
    expect(preferences.values, isEmpty);
  });

  testWidgets('Disabled demo hides public credentials and refuses demo login',
      (tester) async {
    final auth = await testAuth(enabled: false);
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignInScreen.routeName);
    expect(find.text('Isi akun demo'), findsNothing);
    expect(find.textContaining(DemoAccount.password), findsNothing);
    await enterField(tester, 'Email', DemoAccount.email);
    await enterField(tester, 'Kata sandi', DemoAccount.password);
    await tapVisible(tester, submit('Masuk'));
    expect(find.text('Layanan masuk belum tersedia.'), findsOneWidget);
    expect(auth.isSignedIn, isFalse);
    expect(find.byType(HomeScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Primary actions and focus use the shared teal palette',
      (tester) async {
    await pumpApp(tester);
    expect(
      tester
          .widget<ElevatedButton>(submit('Masuk'))
          .style!
          .backgroundColor!
          .resolve({}),
      CampnesiaColors.primary,
    );
    await tapVisible(tester, submit('Masuk'));
    final context = tester.element(field('Email'));
    expect(Theme.of(context).colorScheme.primary, CampnesiaColors.primary);
    expect(Theme.of(context).colorScheme.error, CampnesiaColors.error);
    expect(
      Theme.of(context).scaffoldBackgroundColor,
      CampnesiaColors.background,
    );
    final emailInput = tester.widget<TextField>(
      find.descendant(of: field('Email'), matching: find.byType(TextField)),
    );
    expect(
      (emailInput.decoration!.focusedBorder! as OutlineInputBorder)
          .borderSide
          .color,
      CampnesiaColors.primary,
    );
    // Welcome and commerce screens now share the outdoor identity.
    expect(kPrimaryColor, CampnesiaColors.primary);
  });

  testWidgets('Pending submission disables the button and reports errors',
      (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AuthSubmitButton(
          label: 'Masuk',
          onSubmit: () {
            calls++;
            return pending.future;
          },
        ),
      ),
    ));
    await tester.tap(submit('Masuk'));
    await tester.pump();
    expect(find.text('Memproses…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    expect(calls, 1);
    pending.completeError(StateError('test failure'));
    await tester.pumpAndSettle();
    expect(
      find.text('Permintaan belum dapat diproses. Silakan coba lagi.'),
      findsOneWidget,
    );
    expect(tester.widget<ElevatedButton>(submit('Masuk')).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Small screen supports large text and an open keyboard',
      (tester) async {
    await pumpApp(tester, size: const Size(320, 568), textScale: 2);
    await tapVisible(tester, submit('Masuk'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    await enterField(tester, 'Email', 'ayu@example.com');
    await tapVisible(tester, submit('Masuk'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Daftar akun'));
    await tapVisible(tester, submit('Buat akun'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.widgetWithText(TextButton, 'Masuk'));
    expect(find.byType(SignInScreen), findsOneWidget);
    tester.view.resetViewInsets();
  });
}
