import 'package:flutter/material.dart';

import '../../constants.dart';

import 'components/otp_form.dart';

class OtpScreen extends StatelessWidget {
  static String routeName = "/otp";

  const OtpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Verifikasi OTP"),
      ),
      body: const SizedBox(
        width: double.infinity,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: 16),
                Text(
                  "Verifikasi OTP",
                  style: headingStyle,
                ),
                Text(
                    "Layanan verifikasi OTP belum terhubung. Belum ada kode yang dikirim."),
                OtpForm(),
                SizedBox(height: 20),
                TextButton(
                  onPressed: null,
                  child: Text(
                    "Kirim ulang kode OTP",
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
