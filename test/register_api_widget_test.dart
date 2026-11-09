import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:shop_app/screens/sign_up/sign_up_screen.dart';

import 'widget_test.dart' show pumpApp, field, enterField, tapVisible, submit;

void main() {
  setUpAll(() async {
    await (FontLoader('Plus Jakarta Sans')
          ..addFont(rootBundle
              .load('assets/fonts/plus_jakarta_sans/PlusJakartaSans.ttf')))
        .load();
  });
  Future<void> fillForm(WidgetTester tester) async {
    for (final entry in {
      'Nama lengkap': 'Ayu Lestari',
      'Email': 'ayu@example.test',
      'Nomor telepon': '081234567890',
      'Password': 'CampingBaru2026!',
      'Konfirmasi password': 'CampingBaru2026!',
    }.entries) {
      await enterField(tester, entry.key, entry.value);
    }
  }

  testWidgets(
      'Confirmed registration opens Login with email but no password or session',
      (tester) async {
    final store = MemorySessionTokenStore();
    final auth = AuthController(ApiAuthRepository(
      baseUri: Uri.parse('http://localhost/api/v1/'),
      useCookies: false,
      tokenStore: store,
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/register');
        final data = jsonDecode(request.body) as Map;
        return http.Response(
            jsonEncode({
              'user': {
                'id': 2,
                'name': data['name'],
                'email': data['email'],
                'phone': data['phone']
              }
            }),
            201);
      }),
    ));
    await auth.initialize();
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignUpScreen.routeName);
    await fillForm(tester);
    await tapVisible(tester, submit('Buat akun'));
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Email')).controller!.text,
        'ayu@example.test');
    expect(tester.widget<TextFormField>(field('Password')).controller!.text,
        isEmpty);
    expect(auth.isSignedIn, isFalse);
    expect(await store.read(), isNull);
  });
  testWidgets('Server email errors stay on Register and clear when edited',
      (tester) async {
    final auth = AuthController(ApiAuthRepository(
      baseUri: Uri.parse('http://localhost/api/v1/'),
      useCookies: false,
      tokenStore: MemorySessionTokenStore(),
      client: MockClient((_) async => http.Response(
          jsonEncode({
            'message': 'Periksa kembali data kamu.',
            'errors': {'email': 'Email sudah terdaftar. Silakan masuk.'},
          }),
          422)),
    ));
    await auth.initialize();
    addTearDown(auth.dispose);
    await pumpApp(tester, auth: auth, initialRoute: SignUpScreen.routeName);
    await fillForm(tester);
    await tapVisible(tester, submit('Buat akun'));
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Email sudah terdaftar. Silakan masuk.'), findsOneWidget);
    expect(find.text('Akun berhasil dibuat. Silakan masuk.'), findsNothing);
    await enterField(tester, 'Email', 'other@example.test');
    expect(find.text('Email sudah terdaftar. Silakan masuk.'), findsNothing);
  });
}
