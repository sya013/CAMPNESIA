import 'package:flutter/material.dart';

/// Shared identity tokens for the welcome, auth, and commerce screens.
abstract final class CampnesiaColors {
  static const primary = Color(0xFF166534);
  static const secondary = Color(0xFF22A06B);
  static const background = Color(0xFFF7F9F5);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1C2520);
  static const muted = Color(0xFF66756B);
  static const border = Color(0xFFE4EDE5);
  static const error = Color(0xFFB42318);
  static const photoScrim = Color(0x991C2520);
  static const softGreen = Color(0xFFEDF4EC);
  static const warning = Color(0xFF8F5B13);
  static const warningSurface = Color(0xFFFFF5DF);
}

abstract final class CampnesiaTypography {
  static const family = 'Plus Jakarta Sans';
}

// Existing components share the same outdoor identity as the app shell.
const kPrimaryColor = CampnesiaColors.primary;
const kPrimaryLightColor = CampnesiaColors.softGreen;
const kPrimaryGradientColor = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [CampnesiaColors.primary, CampnesiaColors.secondary],
);
const kSecondaryColor = CampnesiaColors.muted;
const kTextColor = CampnesiaColors.text;
const kBackgroundColor = CampnesiaColors.background;

const kAnimationDuration = Duration(milliseconds: 200);

const headingStyle = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.bold,
  color: kTextColor,
  height: 1.5,
);

const defaultDuration = Duration(milliseconds: 250);

// === FORM ERROR (VERSI BAHASA INDONESIA) ===
final RegExp emailValidatorRegExp =
    RegExp(r"^[a-zA-Z0-9.]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
const String kEmailNullError = "Email tidak boleh kosong";
const String kInvalidEmailError = "Format email tidak valid";
const String kPassNullError = "Password tidak boleh kosong";
const String kShortPassError = "Password terlalu pendek";
const String kMatchPassError = "Password tidak cocok";
const String kNamelNullError = "Nama tidak boleh kosong";
const String kPhoneNumberNullError = "Nomor HP tidak boleh kosong";
const String kAddressNullError = "Alamat tidak boleh kosong";

final otpInputDecoration = InputDecoration(
  contentPadding: const EdgeInsets.symmetric(vertical: 16),
  border: outlineInputBorder(),
  focusedBorder: outlineInputBorder(),
  enabledBorder: outlineInputBorder(),
);

OutlineInputBorder outlineInputBorder() {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(
        color: Colors.grey, width: 0.5), // Border abu-abu tipis
  );
}
