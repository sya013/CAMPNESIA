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
      this.actions,
      this.embedded = false,
      this.maxWidth = 1200});
  final String title, description;
  final Widget child;
  final Widget? bottomNavigationBar;
  final List<Widget>? actions;
  final bool embedded;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Theme(
        data: AppTheme.commerceTheme(context),
        child: Scaffold(
          appBar: AppBar(
              title: Text(title),
              automaticallyImplyLeading: !embedded,
              actions: actions),
          bottomNavigationBar: bottomNavigationBar,
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: context.layout.pagePadding,
              child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (description.isNotEmpty) ...[
                            SizedBox(height: context.layout.space(2)),
                            Text(description,
                                style: Theme.of(context).textTheme.bodySmall),
                            SizedBox(height: context.layout.space(7)),
                          ],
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
        padding: EdgeInsets.symmetric(
            vertical: context.layout.space(10),
            horizontal: context.layout.space(4)),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            SizedBox(height: context.layout.space(5)),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: context.layout.space(3)),
            Text(description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            if (onAction != null && actionLabel != null) ...[
              SizedBox(height: context.layout.space(6)),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ]),
        )),
      );
}
