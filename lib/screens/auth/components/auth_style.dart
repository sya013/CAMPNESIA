import 'package:flutter/material.dart';

import '../../../constants.dart';

/// Styles shared only by the welcome and authentication screens.
abstract final class AuthStyle {
  static const ink = CampnesiaColors.text;
  static const muted = CampnesiaColors.muted;
  static const line = CampnesiaColors.border;
  static const buttonText = CampnesiaTypography.button;

  static ButtonStyle primaryButton(BuildContext context) =>
      (Theme.of(context).elevatedButtonTheme.style ?? const ButtonStyle())
          .copyWith(
        textStyle:
            WidgetStatePropertyAll(Theme.of(context).textTheme.labelLarge),
      );

  static ButtonStyle textButton(BuildContext context) => TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        textStyle: Theme.of(context).textTheme.labelLarge,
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
          color: onPhoto
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.primary,
          size: 30,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'CAMPNESIA',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: onPhoto
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurface,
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
        ColoredBox(
            color: Theme.of(context).extension<CampnesiaBrand>()!.photoScrim),
      ],
    );
  }
}
