import 'package:flutter/material.dart';

class RoundedIconBtn extends StatelessWidget {
  const RoundedIconBtn({
    Key? key,
    required this.icon,
    required this.press,
    required this.tooltip,
    this.showShadow = false,
  }) : super(key: key);

  final IconData icon;
  final GestureTapCancelCallback press;
  final bool showShadow;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      width: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (showShadow)
            BoxShadow(
              offset: const Offset(0, 6),
              blurRadius: 10,
              color:
                  Theme.of(context).colorScheme.shadow.withValues(alpha: 0.2),
            ),
        ],
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: press,
        icon: Icon(icon),
      ),
    );
  }
}
