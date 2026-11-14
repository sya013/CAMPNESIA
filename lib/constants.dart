import 'package:flutter/material.dart';
import 'theme_tokens.dart';
export 'theme_tokens.dart';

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
  fontFamily: CampnesiaTypography.heading,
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
const String kPassNullError = "Kata sandi tidak boleh kosong";
const String kShortPassError = "Kata sandi terlalu pendek";
const String kMatchPassError = "Kata sandi tidak cocok";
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
  return const OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
    borderSide:
        BorderSide(color: Colors.grey, width: 0.5), // Border abu-abu tipis
  );
}
