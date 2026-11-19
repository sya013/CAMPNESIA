import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants.dart';
import '../../theme.dart';
import '../auth/components/auth_style.dart';
import '../sign_in/sign_in_screen.dart';
import '../sign_up/sign_up_screen.dart';

class SplashScreen extends StatelessWidget {
  static String routeName = '/splash';

  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.authTheme(context),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Theme.of(context).colorScheme.onSurface,
          body: Stack(
            children: [
              // Decorative layers never participate in button hit testing.
              const Positioned.fill(
                child: IgnorePointer(child: MountainBackdrop()),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 800;
                    final padding = wide ? 48.0 : 24.0;
                    return SingleChildScrollView(
                      padding: EdgeInsets.all(padding),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: 1120,
                            minHeight: (constraints.maxHeight - padding * 2)
                                .clamp(0.0, double.infinity),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: IntrinsicHeight(
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Align(
                                    alignment: Alignment.topCenter,
                                    child: CampnesiaWordmark(onPhoto: true)),
                                const SizedBox(height: 32),
                                Expanded(
                                    child: Center(
                                        child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 520),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Sewa perlengkapan.\nJelajahi alam.',
                                        textAlign: TextAlign.center,
                                        style: (wide
                                                ? Theme.of(context)
                                                    .textTheme
                                                    .displaySmall
                                                : Theme.of(context)
                                                    .textTheme
                                                    .headlineLarge)
                                            ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary),
                                      ),
                                      const SizedBox(height: 18),
                                      Text(
                                        'Temukan dan sewa perlengkapan camping '
                                        'untuk rencana perjalananmu.',
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary),
                                      ),
                                      const SizedBox(height: 32),
                                      ConstrainedBox(
                                        constraints:
                                            const BoxConstraints(maxWidth: 360),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            ElevatedButton(
                                              style: AuthStyle.primaryButton(
                                                  context),
                                              onPressed: () =>
                                                  Navigator.pushNamed(
                                                context,
                                                SignInScreen.routeName,
                                              ),
                                              child: const Text('Masuk'),
                                            ),
                                            const SizedBox(height: 12),
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .onSurface,
                                                backgroundColor:
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .surface,
                                                minimumSize: const Size(0, 50),
                                                padding:
                                                    const EdgeInsets.all(14),
                                                side: BorderSide(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .surface,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: context
                                                      .layout.controlRadius,
                                                ),
                                                textStyle: AuthStyle.buttonText,
                                              ),
                                              onPressed: () =>
                                                  Navigator.pushNamed(
                                                context,
                                                SignUpScreen.routeName,
                                              ),
                                              child: const Text(
                                                  'Daftar akun baru'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ))),
                                const SizedBox(height: 32),
                              ],
                            )),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
