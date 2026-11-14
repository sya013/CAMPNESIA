import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SocalCard extends StatelessWidget {
  const SocalCard({
    Key? key,
    this.icon,
    this.press,
    required this.tooltip,
  }) : super(key: key);

  final String? icon;
  final Function? press;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: press as void Function()?,
      icon: SvgPicture.asset(icon!, width: 24, height: 24),
    );
  }
}
