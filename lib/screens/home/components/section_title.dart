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
                Text(title,
                    style: TextStyle(
                        color: CampnesiaColors.text,
                        fontSize:
                            MediaQuery.sizeOf(context).width < 600 ? 20 : 22,
                        fontWeight: FontWeight.w700,
                        height: 1.3)),
                if (description != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(description!,
                          style: const TextStyle(
                              color: CampnesiaColors.muted,
                              fontSize: 13,
                              height: 1.5))),
              ])),
          const SizedBox(width: 12),
          TextButton(onPressed: press, child: Text(actionLabel)),
        ],
      );
}
