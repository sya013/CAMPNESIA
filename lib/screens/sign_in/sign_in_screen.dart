import 'package:flutter/material.dart';

import '../../auth/auth_repository.dart';
import '../auth/components/auth_scaffold.dart';
import 'components/sign_form.dart';

class SignInScreen extends StatelessWidget {
  static String routeName = '/sign_in';

  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final result = ModalRoute.of(context)?.settings.arguments;
    return AuthScaffold(
      title: 'Selamat Datang Kembali',
      description: 'Masuk untuk mengelola penyewaan perlengkapan campingmu.',
      child: SignForm(
          registeredEmail: result is RegisteredAccount ? result.email : null),
    );
  }
}
