import 'package:flutter/material.dart';

import '../screens/sign_up/sign_up_screen.dart';

class NoAccountText extends StatelessWidget {
  const NoAccountText({
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          "Belum punya akun? ",
        ),
        TextButton(
          onPressed: () => Navigator.pushNamed(context, SignUpScreen.routeName),
          child: const Text(
            "Daftar akun",
          ),
        ),
      ],
    );
  }
}
