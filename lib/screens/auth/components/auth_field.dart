import 'package:flutter/material.dart';

import '../../../constants.dart';
import 'auth_style.dart';

abstract final class AuthValidators {
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama lengkap tidak boleh kosong.';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email tidak boleh kosong.';
    if (!RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(email)) {
      return 'Masukkan alamat email yang valid.';
    }
    final parts = email.split('@');
    final local = parts.first;
    final domainLabel = RegExp(r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]*[a-zA-Z0-9])?$');
    if (local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..') ||
        parts.last.split('.').any((label) => !domainLabel.hasMatch(label))) {
      return 'Masukkan alamat email yang valid.';
    }
    return null;
  }

  static String? phone(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isEmpty) return 'Nomor telepon tidak boleh kosong.';
    final normalized = phone.replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^(?:08[0-9]{8,11}|(?:\+62|62)8[0-9]{8,11})$')
        .hasMatch(normalized)) {
      return 'Gunakan nomor Indonesia yang valid, diawali 08 atau +62.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password tidak boleh kosong.';
    }
    if (value.length < 8) return 'Password minimal 8 karakter.';
    return null;
  }
}

class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.validator,
    this.keyboardType = TextInputType.text,
    this.autofillHints,
    this.isPassword = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.serverError,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputType keyboardType;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? serverError;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      forceErrorText: widget.serverError,
      keyboardType: widget.isPassword
          ? TextInputType.visiblePassword
          : widget.keyboardType,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      textCapitalization: widget.keyboardType == TextInputType.name
          ? TextCapitalization.words
          : TextCapitalization.none,
      autofillHints: widget.autofillHints,
      obscureText: widget.isPassword && _hidden,
      autocorrect: false,
      enableSuggestions: !widget.isPassword,
      style: const TextStyle(color: AuthStyle.ink, fontSize: 15),
      cursorColor: CampnesiaColors.primary,
      decoration: InputDecoration(
        labelText: widget.label,
        labelStyle: const TextStyle(color: AuthStyle.muted, fontSize: 14),
        floatingLabelStyle: const TextStyle(
          color: CampnesiaColors.primary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        hintText: widget.hint,
        hintStyle: const TextStyle(color: AuthStyle.muted, fontSize: 14),
        filled: true,
        fillColor: CampnesiaColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: border(AuthStyle.line),
        enabledBorder: border(AuthStyle.line),
        focusedBorder: border(CampnesiaColors.primary, 1.5),
        errorBorder: border(Theme.of(context).colorScheme.error),
        focusedErrorBorder: border(Theme.of(context).colorScheme.error, 1.5),
        errorMaxLines: 3,
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: '${_hidden ? 'Tampilkan' : 'Sembunyikan'} '
                    '${widget.label.toLowerCase()}',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 21,
                  color: AuthStyle.muted,
                ),
              )
            : null,
      ),
    );
  }
}

class AuthNotice extends StatelessWidget {
  const AuthNotice(this.message, {super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Semantics(
        liveRegion: true,
        container: true,
        child: Text(
          message!,
          style: const TextStyle(
            color: CampnesiaColors.error,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class AuthSwitch extends StatelessWidget {
  const AuthSwitch({
    super.key,
    required this.prompt,
    required this.label,
    required this.onPressed,
  });

  final String prompt;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prompt, style: const TextStyle(color: AuthStyle.muted)),
        TextButton(
          style: AuthStyle.textButton,
          onPressed: onPressed,
          child: Text(label),
        ),
      ],
    );
  }
}
