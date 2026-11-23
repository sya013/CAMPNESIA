import 'package:flutter/material.dart';

import '../../../constants.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(
      {super.key,
      required this.title,
      required this.press,
      this.description,
      this.actionLabel = 'Lihat semua'});
  final String title, actionLabel;
  final String? description;
  final VoidCallback press;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (description != null)
                  Padding(
                      padding: EdgeInsets.only(top: context.layout.space(2)),
                      child: Text(description!,
                          style: Theme.of(context).textTheme.bodySmall)),
              ])),
          const SizedBox(width: 12),
          TextButton(
              onPressed: press,
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(actionLabel)),
        ],
      );
}
