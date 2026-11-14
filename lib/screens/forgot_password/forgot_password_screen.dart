import 'package:flutter/material.dart';

import 'components/forgot_pass_form.dart';

class ForgotPasswordScreen extends StatelessWidget {
  static String routeName = "/forgot_password";

  const ForgotPasswordScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Lupa kata sandi"),
      ),
      body: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  "Lupa kata sandi",
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Text(
                  "Pemulihan kata sandi belum terhubung ke layanan.",
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                const ForgotPassForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
