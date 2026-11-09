import 'package:flutter/material.dart';

import '../constants.dart';
import '../theme.dart';

class ShopPage extends StatelessWidget {
  const ShopPage(
      {super.key,
      required this.title,
      required this.description,
      required this.child,
      this.bottomNavigationBar,
      this.embedded = false,
      this.maxWidth = 1200});
  final String title, description;
  final Widget child;
  final Widget? bottomNavigationBar;
  final bool embedded;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.commerceTheme(context),
        child: Scaffold(
          appBar: embedded ? null : AppBar(title: Text(title)),
          bottomNavigationBar: bottomNavigationBar,
          backgroundColor: CampnesiaColors.background,
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width < 600 ? 20 : 32),
              child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (embedded)
                            Text(title,
                                style: const TextStyle(
                                    fontSize: 28,
                                    height: 1.2,
                                    color: CampnesiaColors.text,
                                    fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(description,
                              style: const TextStyle(
                                  color: CampnesiaColors.muted, height: 1.6)),
                          const SizedBox(height: 28),
                          child,
                        ]),
                  )),
            ),
          ),
        ),
      );
}

class ShopEmptyState extends StatelessWidget {
  const ShopEmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.description,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String title, description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(children: [
            Icon(icon, size: 40, color: CampnesiaColors.primary),
            const SizedBox(height: 20),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(description,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: CampnesiaColors.muted, height: 1.6)),
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 24),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ]),
        )),
      );
}
