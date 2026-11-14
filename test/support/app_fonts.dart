import 'package:flutter/services.dart';

Future<void> loadAppFonts() async {
  await (FontLoader('Montserrat')
        ..addFont(
            rootBundle.load('assets/fonts/montserrat/Montserrat-Regular.ttf'))
        ..addFont(
            rootBundle.load('assets/fonts/montserrat/Montserrat-SemiBold.ttf'))
        ..addFont(
            rootBundle.load('assets/fonts/montserrat/Montserrat-Bold.ttf')))
      .load();
  await (FontLoader('Lato')
        ..addFont(rootBundle.load('assets/fonts/lato/Lato-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/lato/Lato-Bold.ttf')))
      .load();
  await (FontLoader('Raleway')
        ..addFont(rootBundle.load('assets/fonts/raleway/Raleway-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/raleway/Raleway-SemiBold.ttf'))
        ..addFont(rootBundle.load('assets/fonts/raleway/Raleway-Bold.ttf')))
      .load();
}
