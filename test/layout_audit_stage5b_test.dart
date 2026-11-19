import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/order.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/screens/orders/order_confirmation_screen.dart';
import 'package:shop_app/screens/orders/order_detail_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/details/details_screen.dart';

import 'order_profile_flow_test.dart' show FixtureService;
import 'order_stage4_test.dart' show snapshot;
import 'support/app_fonts.dart';
import 'widget_test.dart' show pumpApp, tapVisible, field;

void checkIcons(WidgetTester tester) {
  for (final element in find.byType(IconButton).evaluate()) {
    final button = element.widget as IconButton;
    expect(button.tooltip, isNotEmpty, reason: 'Ikon harus berlabel');
    final size = tester.getSize(find.byWidget(button));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  }
}

void main() {
  setUpAll(loadAppFonts);
  testWidgets('Login keyboard focus moves from Email to Kata sandi',
      (tester) async {
    await pumpApp(tester,
        initialRoute: '/sign_in', size: const Size(360, 640), textScale: 2);
    await tester.tap(field('Email'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final password = tester.widget<EditableText>(find.descendant(
        of: field('Kata sandi'), matching: find.byType(EditableText)));
    expect(password.focusNode.hasFocus, true);
    expect(tester.takeException(), isNull);
  });
  for (final scale in [1.0, 1.3, 2.0]) {
    for (final route in [
      '/splash',
      '/sign_in',
      '/sign_up',
      '/forgot_password',
      '/login_success',
      '/complete_profile',
      '/otp',
      '/home',
      '/products',
      '/details',
      '/cart',
      '/order_history',
      '/profile'
    ]) {
      testWidgets('$route at 360x640 scale $scale, icon labels and targets',
          (tester) async {
        final service = FixtureService();
        final auth = service.controller(MemorySessionTokenStore());
        await auth.initialize();
        await auth.signIn('ayu@example.test', 'Camping2026!');
        addTearDown(auth.dispose);
        await pumpApp(tester,
            auth: auth, size: const Size(360, 640), textScale: scale);
        final context =
            tester.element(find.byType(ProfileScreen, skipOffstage: false));
        if (route == '/cart') {
          final date = DateTime.now().add(const Duration(days: 2));
          context.read<GlobalState>().addToCart(
              product: demoProducts.first,
              quantity: 1,
              startDate: date,
              endDate: date);
        }
        Navigator.of(context).pushNamed(route,
            arguments: route == '/details'
                ? ProductDetailsArguments(product: demoProducts.first)
                : null);
        await tester.pumpAndSettle();
        checkIcons(tester);
        // Scroll to force lazy content and the bottom controls to lay out too.
        final scrolls = find.byType(Scrollable);
        for (final scroll in scrolls.evaluate().toList()) {
          final state = (scroll as StatefulElement).state as ScrollableState;
          if (axisDirectionToAxis(state.axisDirection) == Axis.vertical &&
              state.position.hasContentDimensions) {
            state.position.jumpTo(state.position.maxScrollExtent);
          }
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
        'All navigation destinations, profile dialog and guide at scale $scale',
        (tester) async {
      final service = FixtureService();
      final auth = service.controller(MemorySessionTokenStore());
      await auth.initialize();
      await auth.signIn('ayu@example.test', 'Camping2026!');
      addTearDown(auth.dispose);
      await pumpApp(tester,
          auth: auth, size: const Size(360, 640), textScale: scale);
      for (final label in [
        'Katalog',
        'Pesanan',
        'Profil',
        'Beranda',
        'Profil'
      ]) {
        await tapVisible(
            tester,
            find.descendant(
                of: find.byType(NavigationBar), matching: find.text(label)));
        expect(tester.takeException(), isNull);
      }
      await tapVisible(tester, find.text('Ubah profil'));
      checkIcons(tester);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Batal'));
      await tapVisible(tester, find.text('Panduan dan ketentuan'));
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Mengerti'));
      await tapVisible(tester, find.text('Keluar akun'));
      await tapVisible(tester, find.text('Batal'));
      expect(tester.takeException(), isNull);
    });

    for (final row in [
      ('pending', 'unpaid', null),
      ('confirmed', 'paid', 'approved'),
      ('ongoing', 'paid', 'approved'),
      ('completed', 'paid', 'approved'),
      ('cancelled', 'unpaid', null),
      ('pending', 'review', 'pending'),
      ('pending', 'unpaid', 'rejected'),
      ('confirmed', 'partial', 'approved'),
      ('pending', 'expired', null),
    ]) {
      testWidgets(
          'Order detail ${row.$1}/${row.$2}/${row.$3} and confirmation at 360x640 scale $scale',
          (tester) async {
        final service = FixtureService();
        final auth = service.controller(MemorySessionTokenStore());
        await auth.initialize();
        await auth.signIn('ayu@example.test', 'Camping2026!');
        addTearDown(auth.dispose);
        await pumpApp(tester,
            auth: auth, size: const Size(360, 640), textScale: scale);
        final context =
            tester.element(find.byType(ProfileScreen, skipOffstage: false));
        final order = Order.fromApi(snapshot(row.$1, row.$2, proof: row.$3));
        // No backend refresh for this layout fixture; use its actual snapshot.
        final state = GlobalState()..setSessionUser(auth.user);
        addTearDown(state.dispose);
        for (final screen in [
          OrderDetailScreen(order: order),
          OrderConfirmationScreen(order: order)
        ]) {
          Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  ChangeNotifierProvider.value(value: state, child: screen)));
          await tester.pumpAndSettle();
          checkIcons(tester);
          final list = find.byType(Scrollable).first;
          final scroll = tester.state<ScrollableState>(list);
          scroll.position.jumpTo(scroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          Navigator.of(tester.element(find.byType(screen.runtimeType))).pop();
          await tester.pumpAndSettle();
        }
      });
    }
  }
}
