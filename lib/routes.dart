import 'package:flutter/material.dart';
import 'package:shop_app/screens/products/products_screen.dart';

import 'auth/auth_gate.dart';
import 'screens/cart/cart_screen.dart';
import 'screens/complete_profile/complete_profile_screen.dart';
import 'screens/details/details_screen.dart';
import 'screens/forgot_password/forgot_password_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/init_screen.dart';
import 'screens/login_success/login_success_screen.dart';
import 'screens/otp/otp_screen.dart';
import 'screens/orders/order_history_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/sign_in/sign_in_screen.dart';
import 'screens/sign_up/sign_up_screen.dart';
import 'screens/splash/splash_screen.dart';

// We use name route
// All our routes will be available here
final Map<String, WidgetBuilder> _screens = {
  InitScreen.routeName: (context) => const InitScreen(),
  SplashScreen.routeName: (context) => const SplashScreen(),
  SignInScreen.routeName: (context) => const SignInScreen(),
  ForgotPasswordScreen.routeName: (context) => const ForgotPasswordScreen(),
  LoginSuccessScreen.routeName: (context) => const LoginSuccessScreen(),
  SignUpScreen.routeName: (context) => const SignUpScreen(),
  CompleteProfileScreen.routeName: (context) => const CompleteProfileScreen(),
  OtpScreen.routeName: (context) => const OtpScreen(),
  HomeScreen.routeName: (context) => const HomeScreen(),
  ProductsScreen.routeName: (context) => const ProductsScreen(),
  DetailsScreen.routeName: (context) => const DetailsScreen(),
  CartScreen.routeName: (context) => const CartScreen(),
  OrderHistoryScreen.routeName: (context) => const OrderHistoryScreen(),
  ProfileScreen.routeName: (context) => const ProfileScreen(),
};

final _publicRoutes = {
  SplashScreen.routeName,
  SignInScreen.routeName,
  SignUpScreen.routeName,
  ForgotPasswordScreen.routeName,
};

final Map<String, WidgetBuilder> routes = {
  for (final entry in _screens.entries)
    entry.key: _publicRoutes.contains(entry.key)
        ? entry.value
        : (context) => AuthGate(builder: entry.value),
};

/// Restore signed-in users to the app shell. Guests cannot open private routes
/// through startup URLs; auth links keep Splash as their previous page.
List<Route<dynamic>> generateInitialRoutes(
  String initialRoute, {
  bool isSignedIn = false,
}) {
  final isWelcomeFlow = initialRoute == SplashScreen.routeName ||
      initialRoute == SignInScreen.routeName ||
      initialRoute == SignUpScreen.routeName;
  final String root;
  final String destination;
  if (isSignedIn) {
    root = InitScreen.routeName;
    destination = isWelcomeFlow || !routes.containsKey(initialRoute)
        ? root
        : initialRoute;
  } else if (!_publicRoutes.contains(initialRoute)) {
    root = SignInScreen.routeName;
    destination = root;
  } else {
    root = SplashScreen.routeName;
    destination = initialRoute;
  }
  return [
    for (final name in [root, if (destination != root) destination])
      MaterialPageRoute<void>(
        settings: RouteSettings(name: name),
        builder: routes[name]!,
      ),
  ];
}
