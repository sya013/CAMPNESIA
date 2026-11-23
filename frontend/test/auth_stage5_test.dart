import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:shop_app/screens/sign_up/sign_up_screen.dart';
import 'package:shop_app/screens/profile/components/edit_profile_dialog.dart';
import 'package:shop_app/screens/auth/components/auth_field.dart';
import 'order_profile_flow_test.dart' show FixtureService;
import 'support/app_fonts.dart';
import 'widget_test.dart' show pumpApp, tapVisible, enterField, field, submit;

Future<AuthController> apiAuth(http.Client client) async {
  final auth = AuthController(ApiAuthRepository(
      baseUri: Uri.parse('http://localhost/api/v1/'),
      client: client,
      tokenStore: MemorySessionTokenStore()));
  await auth.initialize();
  addTearDown(auth.dispose);
  return auth;
}

void main() {
  setUpAll(loadAppFonts);
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('Welcome and auth helpers fit 360x640 at scale $scale',
        (tester) async {
      await pumpApp(tester, size: const Size(360, 640), textScale: scale);
      expect(find.text('Sewa perlengkapan outdoor'), findsNothing);
      expect(
          tester.widgetList<Image>(find.byType(Image)).any((image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName ==
                  'assets/images/campnesia_mountain.jpg'),
          true);
      await tapVisible(tester, submit('Masuk'));
      expect(find.text('Masuk'), findsNWidgets(2));
      expect(find.text('Selamat datang kembali'), findsNothing);
      expect(find.text('Lupa kata sandi?'), findsNothing);
      await enterField(tester, 'Kata sandi', 'Camping2026!');
      final eye = find.byWidgetPredicate((widget) =>
          widget is IconButton && widget.tooltip == 'Tampilkan kata sandi');
      expect(tester.getSize(eye).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(eye).height, greaterThanOrEqualTo(48));
      await tapVisible(tester, eye);
      expect(
          tester
              .widget<EditableText>(find.descendant(
                  of: field('Kata sandi'), matching: find.byType(EditableText)))
              .obscureText,
          false);
      expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);
      await tapVisible(tester, find.text('Daftar akun'));
      await enterField(tester, 'Nomor telepon', '+6281234567890');
      await enterField(tester, 'Kata sandi', 'Camping2026!');
      expect(find.text('Gunakan nomor Indonesia yang diawali 08 atau +62.'),
          findsOneWidget);
      expect(
          find.text('Panjang kata sandi: minimal 8 karakter.'), findsOneWidget);
      expect(
          tester
              .widget<AuthField>(find.ancestor(
                  of: field('Nomor telepon'), matching: find.byType(AuthField)))
              .hint,
          isEmpty);
      expect(find.byType(Checkbox), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Profile labels, counter and telephone validation fit scale $scale',
        (tester) async {
      final service = FixtureService();
      final auth = service.controller(MemorySessionTokenStore());
      await auth.initialize();
      await auth.signIn('ayu@example.test', 'Camping2026!');
      addTearDown(auth.dispose);
      await pumpApp(tester,
          auth: auth, size: const Size(360, 640), textScale: scale);
      await tapVisible(tester, find.byTooltip('Profil'));
      expect(find.text('Akun penyewa'), findsNothing);
      expect(find.text('Hapus akun'), findsNothing);
      await tapVisible(tester, find.text('Ubah profil'));
      expect(find.text('Email tidak bisa diubah.'), findsOneWidget);
      final inputs = find.descendant(
          of: find.byType(EditProfileDialog),
          matching: find.byType(TextFormField));
      expect(
          tester
              .widget<InputDecorator>(find.descendant(
                  of: inputs.first, matching: find.byType(InputDecorator)))
              .decoration
              .labelText,
          isNull);
      expect(
          tester
              .widget<InputDecorator>(find.descendant(
                  of: inputs.last, matching: find.byType(InputDecorator)))
              .decoration
              .labelText,
          isNull);
      expect(find.text('3/100'), findsNothing);
      await tester.enterText(inputs.first, List.filled(90, 'A').join());
      await tester.pumpAndSettle();
      expect(find.text('90/100'), findsOneWidget);
      await tester.enterText(inputs.first, 'Ayu');
      await tester.ensureVisible(inputs.last);
      await tester.enterText(inputs.last, 'abc123');
      await tapVisible(tester, find.text('Simpan perubahan'));
      expect(
          find.text('Gunakan nomor Indonesia yang valid, diawali 08 atau +62.'),
          findsOneWidget);
      expect(service.user['phone'], '081234567890');
      await tapVisible(tester, find.text('Batal'));
      await tapVisible(tester, find.text('Keluar akun'));
      await tapVisible(tester, find.text('Batal'));
      expect(auth.isSignedIn, true);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Login shows server credential message and a different connection failure with loading',
      (tester) async {
    var offline = false;
    final gate = Completer<void>();
    var requests = 0;
    final auth = await apiAuth(MockClient((request) async {
      requests++;
      await gate.future;
      if (offline) throw http.ClientException('offline fixture');
      return http.Response(
          jsonEncode({
            'message': 'Surel atau kata sandi salah.',
            'errors': {
              'email': ['Surel atau kata sandi salah.']
            }
          }),
          422);
    }));
    await pumpApp(tester, auth: auth, initialRoute: SignInScreen.routeName);
    await enterField(tester, 'Email', 'ayu@example.test');
    await enterField(tester, 'Kata sandi', 'Camping2026!');
    await tester.showKeyboard(field('Kata sandi'));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Memproses…'), findsOneWidget);
    expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Memproses…'))
            .onPressed,
        isNull);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Surel atau kata sandi salah.'), findsOneWidget);
    expect(auth.isSignedIn, false);
    offline = true;
    await tapVisible(tester, submit('Masuk'));
    expect(
        find.text(
            'Tidak dapat terhubung ke layanan. Periksa koneksi lalu coba lagi.'),
        findsOneWidget);
    expect(requests, 2);
    expect(auth.isSignedIn, false);
  });

  testWidgets(
      'Server email validation is placed on Email without list punctuation',
      (tester) async {
    final auth = await apiAuth(MockClient((request) async => http.Response(
        jsonEncode({
          'message': 'Surel sudah digunakan.',
          'errors': {
            'email': ['Surel sudah digunakan.']
          }
        }),
        422)));
    await pumpApp(tester, auth: auth, initialRoute: SignUpScreen.routeName);
    await enterField(tester, 'Nama lengkap', 'Ayu');
    await enterField(tester, 'Email', 'ayu@example.test');
    await enterField(tester, 'Nomor telepon', '081234567890');
    await enterField(tester, 'Kata sandi', 'Camping2026!');
    await enterField(tester, 'Konfirmasi kata sandi', 'Camping2026!');
    await tapVisible(tester, submit('Buat akun'));
    expect(tester.widget<TextFormField>(field('Email')).forceErrorText,
        'Surel sudah digunakan.');
    expect(find.text('[Surel sudah digunakan.]'), findsNothing);
    expect(auth.isSignedIn, false);
    expect(tester.takeException(), isNull);
  });
}
