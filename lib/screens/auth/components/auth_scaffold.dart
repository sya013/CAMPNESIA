import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../theme.dart';
import '../../splash/splash_screen.dart';
import 'auth_style.dart';

/// Reuse the previous auth page when switching back, preserving entered data.
void openAuthScreen(BuildContext context, String routeName) {
  final current = ModalRoute.of(context)?.settings;
  if (current?.arguments == routeName && Navigator.canPop(context)) {
    Navigator.pop(context);
  } else {
    Navigator.pushNamed(context, routeName, arguments: current?.name);
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.authTheme(context),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000;
              final form = SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 48 : 24,
                  vertical: 24,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextButton.icon(
                          style: AuthStyle.textButton(context),
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacementNamed(
                                context,
                                SplashScreen.routeName,
                              );
                            }
                          },
                          icon: const Icon(Icons.arrow_back, size: 20),
                          label: const Text('Kembali'),
                        ),
                        const SizedBox(height: 28),
                        if (!wide) ...[
                          const CampnesiaWordmark(),
                          const SizedBox(height: 32),
                        ],
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        if (description.isNotEmpty) ...[
                          SizedBox(height: context.layout.space(3)),
                          Text(description,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                        const SizedBox(height: 32),
                        child,
                      ],
                    ),
                  ),
                ),
              );
              if (!wide) return form;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const IgnorePointer(child: MountainBackdrop()),
                        SingleChildScrollView(
                          padding: const EdgeInsets.all(48),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: (constraints.maxHeight - 96)
                                  .clamp(0.0, double.infinity),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const CampnesiaWordmark(onPhoto: true),
                                const SizedBox(height: 80),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kelola sewa alat\ndari satu akun.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineLarge
                                          ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      'Masuk untuk memilih alat, mengajukan sewa, '
                                      'dan melihat perkembangan pesananmu.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onPrimary),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(flex: 6, child: form),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
