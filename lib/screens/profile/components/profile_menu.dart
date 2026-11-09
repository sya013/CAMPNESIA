import 'package:flutter/material.dart';

import '../../../constants.dart';

class ProfileMenu extends StatelessWidget {
  const ProfileMenu(
      {super.key,
      required this.text,
      required this.icon,
      this.press,
      this.textColor,
      this.subtitle});
  final String text;
  final String? subtitle;
  final IconData icon;
  final VoidCallback? press;
  final Color? textColor;
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        leading:
            Icon(icon, color: textColor ?? CampnesiaColors.primary, size: 23),
        title: Text(text,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: textColor ?? CampnesiaColors.text)),
        subtitle: subtitle == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(subtitle!,
                    style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: CampnesiaColors.muted))),
        trailing: const Icon(Icons.chevron_right,
            size: 20, color: CampnesiaColors.muted),
        onTap: press,
      ));
}
