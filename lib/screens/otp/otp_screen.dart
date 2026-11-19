import 'package:flutter/material.dart';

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
      body: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  "Verifikasi OTP",
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Text(
                    "Layanan verifikasi OTP belum terhubung. Belum ada kode yang dikirim."),
                const OtpForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
