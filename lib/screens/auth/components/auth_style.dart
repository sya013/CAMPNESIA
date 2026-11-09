import 'package:flutter/material.dart';

import '../../../constants.dart';

/// Styles shared only by the welcome and authentication screens.
abstract final class AuthStyle {
  static const ink = CampnesiaColors.text;
  static const muted = CampnesiaColors.muted;
  static const line = CampnesiaColors.border;
  static const buttonText = TextStyle(
    fontFamily: CampnesiaTypography.family,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  static ButtonStyle get primaryButton => ElevatedButton.styleFrom(
        backgroundColor: CampnesiaColors.primary,
        foregroundColor: CampnesiaColors.surface,
        disabledBackgroundColor: CampnesiaColors.primary,
        disabledForegroundColor: CampnesiaColors.surface,
        elevation: 0,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.all(14),
        textStyle: buttonText,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );

  static ButtonStyle get textButton => TextButton.styleFrom(
        foregroundColor: CampnesiaColors.primary,
        textStyle: buttonText.copyWith(fontSize: 14),
      );
}

class CampnesiaWordmark extends StatelessWidget {
  const CampnesiaWordmark({super.key, this.onPhoto = false});

  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.terrain_rounded,
          color: onPhoto ? CampnesiaColors.surface : CampnesiaColors.primary,
          size: 30,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'CAMPNESIA',
            style: TextStyle(
              color: onPhoto ? CampnesiaColors.surface : AuthStyle.ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }
}

class MountainBackdrop extends StatelessWidget {
  const MountainBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/campnesia_mountain.jpg',
          fit: BoxFit.cover,
          alignment: const Alignment(0, .25),
          excludeFromSemantics: true,
        ),
        // A single scrim keeps white copy legible over sky and clouds.
        const ColoredBox(color: CampnesiaColors.photoScrim),
      ],
    );
  }
}
