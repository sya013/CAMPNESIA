import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_app/auth/api/session_token_store.dart';
import 'package:shop_app/helper/global_state.dart';
import 'package:shop_app/models/cart.dart';
import 'package:shop_app/models/product.dart';
import 'package:shop_app/routes.dart' as app;
import 'package:shop_app/screens/cart/cart_screen.dart';
import 'package:shop_app/screens/complete_profile/complete_profile_screen.dart';
import 'package:shop_app/screens/details/details_screen.dart';
import 'package:shop_app/screens/forgot_password/forgot_password_screen.dart';
import 'package:shop_app/screens/home/home_screen.dart';
import 'package:shop_app/screens/init_screen.dart';
import 'package:shop_app/screens/login_success/login_success_screen.dart';
import 'package:shop_app/screens/orders/order_history_screen.dart';
import 'package:shop_app/screens/otp/otp_screen.dart';
import 'package:shop_app/screens/products/products_screen.dart';
import 'package:shop_app/screens/profile/profile_screen.dart';
import 'package:shop_app/screens/sign_in/sign_in_screen.dart';
import 'package:shop_app/screens/sign_up/sign_up_screen.dart';
import 'package:shop_app/screens/splash/splash_screen.dart';

import 'laravel_contract_test.dart' show orderJson;
import 'order_profile_flow_test.dart' show FixtureService;
import 'support/app_fonts.dart';
import 'support/auth_test_support.dart' show ImageHttpOverrides;
import 'widget_test.dart' show pumpApp;

// The shell '/' already has responsive/navigation tests in shop_responsive_test
// and theme_foundation_test. Audit the other 13 registered routes here, including
// legacy routes that still exist in the application's route table.
final _routes = <String, Type>{
  SplashScreen.routeName: SplashScreen,
  SignInScreen.routeName: SignInScreen,
  SignUpScreen.routeName: SignUpScreen,
  ForgotPasswordScreen.routeName: ForgotPasswordScreen,
  LoginSuccessScreen.routeName: LoginSuccessScreen,
  CompleteProfileScreen.routeName: CompleteProfileScreen,
  OtpScreen.routeName: OtpScreen,
  HomeScreen.routeName: HomeScreen,
  ProductsScreen.routeName: ProductsScreen,
  DetailsScreen.routeName: DetailsScreen,
  CartScreen.routeName: CartScreen,
  OrderHistoryScreen.routeName: OrderHistoryScreen,
  ProfileScreen.routeName: ProfileScreen,
};

void _expectNoLayoutErrors(WidgetTester tester, String stage) {
  // Do not filter or suppress Flutter errors: RenderFlex overflow and other
  // layout exceptions must fail the audit at the step that produced them.
  expect(tester.takeException(), isNull, reason: stage);
}

bool _inRoute(BuildContext context, ModalRoute<dynamic> route) =>
    context.mounted && identical(ModalRoute.of(context), route);

Future<void> _auditScrollExtents(
  WidgetTester tester,
  ModalRoute<dynamic> route,
  String label,
) async {
  final scrollables = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((state) => _inRoute(state.context, route))
      .toList();
  for (final scrollable in scrollables) {
    if (!scrollable.mounted) continue;
    final position = scrollable.position;
    if (!position.hasContentDimensions || position.viewportDimension <= 0) {
      continue;
    }
    // Exercise content below/beside the first viewport, including lazy lists.
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    for (
      var step = 0;
      position.pixels < position.maxScrollExtent && step < 40;
      step++
    ) {
      position.jumpTo(
        (position.pixels + position.viewportDimension * .75)
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble(),
      );
      await tester.pumpAndSettle();
      _expectNoLayoutErrors(tester, '$label scroll $step');
    }
    expect(
      position.pixels,
      closeTo(position.maxScrollExtent, .5),
      reason: '$label: audit must reach the end of each scrollable',
    );
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    _expectNoLayoutErrors(tester, '$label scroll reset');
  }
}

bool _enabledControl(Widget widget) {
  if (widget is ButtonStyleButton) {
    return widget.onPressed != null || widget.onLongPress != null;
  }
  if (widget is IconButton) return widget.onPressed != null;
  if (widget is EditableText) return widget.focusNode.canRequestFocus;
  if (widget is InkResponse) {
    return widget.onTap != null || widget.onLongPress != null;
  }
  if (widget is RawChip) {
    return widget.isEnabled &&
        (widget.onPressed != null ||
            widget.onSelected != null ||
            widget.onDeleted != null);
  }
  if (widget is DropdownButton) return widget.onChanged != null;
  if (widget is Checkbox) return widget.onChanged != null;
  if (widget is Switch) return widget.onChanged != null;
  // Radio resolves RadioGroup/registry and explicit enabled state into RawRadio.
  if (widget is RawRadio) return widget.enabled;
  return false;
}

bool _ownsFocus(Element control, FocusNode node) {
  final context = node.context;
  if (context == null || !context.mounted || !control.mounted) return false;
  if (identical(context, control)) return true;
  var descendant = false;
  context.visitAncestorElements((ancestor) {
    if (identical(ancestor, control)) {
      descendant = true;
      return false;
    }
    return true;
  });
  // Some controls wrap their gesture detector in Focus; others place Focus
  // inside the public button widget. Support both structures, not debug labels.
  return descendant || identical(Focus.maybeOf(control), node);
}

Future<void> _auditTabFocus(
  WidgetTester tester,
  ModalRoute<dynamic> route,
  String label,
) async {
  final controls = find
      .byWidgetPredicate(_enabledControl)
      .evaluate()
      .where((element) => _inRoute(element, route))
      .toList();
  final nodes = FocusManager.instance.rootScope.traversalDescendants.where((
    node,
  ) {
    final context = node.context;
    return node is! FocusScopeNode &&
        node.canRequestFocus &&
        !node.skipTraversal &&
        context != null &&
        _inRoute(context, route);
  }).toSet();
  expect(
    controls,
    isNotEmpty,
    reason: '$label: no interactive controls audited',
  );
  final targets = <Element, Set<FocusNode>>{};
  // Capture diagnostics before lazy lists or carousels dispose their elements.
  final targetTypes = <Element, Type>{};
  for (final control in controls) {
    final owners = nodes.where((node) => _ownsFocus(control, node)).toSet();
    expect(
      owners,
      isNotEmpty,
      reason:
          '$label: enabled ${control.widget.runtimeType} has no Tab focus target',
    );
    targets[control] = owners;
    targetTypes[control] = control.widget.runtimeType;
  }

  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
  final visited = <FocusNode>{};
  // Traverse with real key events. Never requestFocus on the expected targets,
  // which would hide skipped controls or a trapped traversal order.
  for (var step = 0; step < nodes.length * 3 + 8; step++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    _expectNoLayoutErrors(tester, '$label Tab $step');
    final focus = FocusManager.instance.primaryFocus;
    expect(focus, isNotNull, reason: '$label: Tab lost primary focus');
    expect(
      focus,
      isNot(isA<FocusScopeNode>()),
      reason: '$label: Tab stopped at a scope instead of a control',
    );
    expect(focus!.context, isNotNull);
    expect(
      _inRoute(focus.context!, route),
      isTrue,
      reason: '$label: focus escaped to an inactive route',
    );
    expect(focus.canRequestFocus && !focus.skipTraversal, isTrue);
    visited.add(focus);
    if (targets.values.every((owners) => owners.any(visited.contains))) break;
  }
  for (final target in targets.entries) {
    expect(
      target.value.any(visited.contains),
      isTrue,
      reason: '$label: Tab never reached ${targetTypes[target.key]}',
    );
  }

  // Check reverse traversal too, without activating controls or submitting forms.
  await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  try {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  } finally {
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  }
  final reverse = FocusManager.instance.primaryFocus;
  expect(reverse?.context, isNotNull);
  expect(
    _inRoute(reverse!.context!, route),
    isTrue,
    reason: '$label: Shift+Tab escaped the current route',
  );
  _expectNoLayoutErrors(tester, '$label Shift+Tab');
}

void main() {
  setUpAll(() async {
    await loadAppFonts();
    expect(_routes.length, 13);
    expect(
      _routes.keys.toSet(),
      app.routes.keys.where((route) => route != InitScreen.routeName).toSet(),
      reason: 'Keep the audit matrix aligned with the registered routes',
    );
  });
  setUp(() async {
    final previous = HttpOverrides.current;
    final bytes = await rootBundle.load('assets/images/splash_1.png');
    HttpOverrides.global = ImageHttpOverrides(bytes.buffer.asUint8List());
    addTearDown(() => HttpOverrides.global = previous);
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    for (final entry in _routes.entries) {
      testWidgets('Layout + keyboard audit ${entry.key} at text scale $scale', (
        tester,
      ) async {
        final label = '${entry.key}, scale=$scale, viewport=360x640';
        final service = FixtureService()..orders.add(orderJson());
        final auth = service.controller(MemorySessionTokenStore());
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          auth.dispose();
          service.client.close();
        });
        await auth.initialize();
        await auth.signIn('ayu@example.test', 'test-only');
        await pumpApp(
          tester,
          auth: auth,
          size: const Size(360, 640),
          textScale: scale,
        );
        final shell = tester.element(find.byType(InitScreen));
        if (entry.key == CartScreen.routeName) {
          final start = Cart.dateOnly(DateTime.now())
              .add(const Duration(days: 4));
          shell.read<GlobalState>().addToCart(
            product: demoProducts.first,
            quantity: 2,
            startDate: start,
            endDate: start.add(const Duration(days: 2)),
          );
        }
        final navigator = Navigator.of(shell);
        unawaited(
          navigator.pushNamed<void>(
            entry.key,
            arguments: entry.key == DetailsScreen.routeName
                ? ProductDetailsArguments(product: demoProducts.first)
                : null,
          ),
        );
        await tester.pumpAndSettle();
        _expectNoLayoutErrors(tester, '$label initial layout');
        final screen = find.byType(entry.value);
        expect(
          screen,
          findsOneWidget,
          reason: '$label: audit the requested screen',
        );
        final context = tester.element(screen);
        final route = ModalRoute.of(context)!;
        expect(route.settings.name, entry.key);
        expect(route.isCurrent, isTrue);
        expect(
          MediaQuery.textScalerOf(context).scale(10),
          closeTo(10 * scale, .01),
        );
        await _auditScrollExtents(tester, route, label);
        await _auditTabFocus(tester, route, label);
        _expectNoLayoutErrors(tester, '$label final layout');
      });
    }
  }
}
