import 'package:flutter/material.dart';

import '../../auth/auth_repository.dart';
import '../../constants.dart';
import '../auth/components/auth_scaffold.dart';
import 'components/sign_form.dart';

class SignInScreen extends StatelessWidget {
  static String routeName = '/sign_in';

  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final result = ModalRoute.of(context)?.settings.arguments;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme:
            theme.textTheme.apply(fontFamily: CampnesiaTypography.heading),
        primaryTextTheme: theme.primaryTextTheme
            .apply(fontFamily: CampnesiaTypography.heading),
      ),
      child: AuthScaffold(
        title: 'Masuk',
        description: '',
        child: SignForm(
            registeredEmail: result is RegisteredAccount ? result.email : null),
      ),
    );
  }
}
