import 'package:flutter/material.dart';

import '../../constants.dart';
import '../auth/components/auth_scaffold.dart';
import 'components/sign_up_form.dart';

class SignUpScreen extends StatelessWidget {
  static String routeName = '/sign_up';

  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: CampnesiaTypography.heading),
        primaryTextTheme:
            theme.primaryTextTheme.apply(fontFamily: CampnesiaTypography.heading),
      ),
      child: const AuthScaffold(
        title: 'Daftar akun',
        description: 'Lengkapi data diri untuk mempersiapkan penyewaan '
            'perlengkapan camping.',
        child: SignUpForm(),
      ),
    );
  }
}
