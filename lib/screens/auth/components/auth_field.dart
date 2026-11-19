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
      return 'Kata sandi tidak boleh kosong.';
    }
    if (value.length < 8) return 'Kata sandi minimal 8 karakter.';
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
    this.helperText,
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
  final String? helperText;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  OutlineInputBorder border(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: context.layout.controlRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextFormField(
        controller: widget.controller,
        validator: widget.validator,
        forceErrorText: widget.serverError,
        errorBuilder: (context, error) => Text(error,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error)),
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
        style: Theme.of(context).textTheme.bodyLarge,
        cursorColor: Theme.of(context).colorScheme.primary,
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: Theme.of(context).textTheme.bodySmall,
          floatingLabelStyle: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          hintText: widget.hint,
          hintStyle: Theme.of(context).textTheme.bodySmall,
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
          contentPadding: EdgeInsets.all(context.layout.space(4)),
          border: border(Theme.of(context).colorScheme.outline),
          enabledBorder: border(Theme.of(context).colorScheme.outline),
          focusedBorder: border(Theme.of(context).colorScheme.primary, 1.5),
          errorBorder: border(Theme.of(context).colorScheme.error),
          focusedErrorBorder: border(Theme.of(context).colorScheme.error, 1.5),
          suffixIcon: widget.isPassword
              ? IconButton(
                  tooltip: '${_hidden ? 'Tampilkan' : 'Sembunyikan'} '
                      '${widget.label.toLowerCase()}',
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                )
              : null,
        ),
      ),
      if (widget.helperText != null)
        Padding(
            padding: EdgeInsets.only(top: context.layout.space(2)),
            child: Text(widget.helperText!,
                style: Theme.of(context).textTheme.bodySmall)),
    ]);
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
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.error),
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
        Text(prompt, style: Theme.of(context).textTheme.bodySmall),
        TextButton(
          style: AuthStyle.textButton(context),
          onPressed: onPressed,
          child: Text(label),
        ),
      ],
    );
  }
}
