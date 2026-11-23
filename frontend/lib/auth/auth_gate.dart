import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/sign_in/sign_in_screen.dart';
import 'auth_controller.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.builder});
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (!auth.initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isSignedIn) return const SignInScreen();
    return builder(context);
  }
}
