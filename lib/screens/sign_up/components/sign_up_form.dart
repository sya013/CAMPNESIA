import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/auth_controller.dart';
import '../../../auth/auth_repository.dart';

import '../../auth/components/auth_field.dart';
import '../../auth/components/auth_scaffold.dart';
import '../../auth/components/auth_submit_button.dart';
import '../../sign_in/sign_in_screen.dart';

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key});

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _notice;
  Map<String, String> _serverErrors = {};
  bool _submitting = false;
  bool _canRetry = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _notice = null;
      _serverErrors = {};
    });
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final user =
          await context.read<AuthController>().register(RegistrationInput(
                name: _name.text,
                email: _email.text,
                phone: _phone.text,
                password: _password.text,
                confirmation: _confirmation.text,
              ));
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
          context, SignInScreen.routeName, (_) => false,
          arguments: RegisteredAccount(user.email));
    } on AuthFailure catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.message;
          _serverErrors = error.fieldErrors;
          _canRetry = error.canRetry;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _validateConfirmation(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ulangi kata sandi kamu.';
    }
    if (value != _password.text) return 'Konfirmasi kata sandi tidak cocok.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: () {
        if (_notice != null || _serverErrors.isNotEmpty) {
          setState(() {
            _notice = null;
            _serverErrors = {};
          });
        }
      },
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthField(
              label: 'Nama lengkap',
              hint: 'Nama lengkap kamu',
              controller: _name,
              validator: AuthValidators.name,
              serverError: _serverErrors['name'],
              keyboardType: TextInputType.name,
              autofillHints: const [AutofillHints.name],
            ),
            const SizedBox(height: 24),
            AuthField(
              label: 'Email',
              hint: 'nama@email.com',
              controller: _email,
              validator: AuthValidators.email,
              serverError: _serverErrors['email'],
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: 24),
            AuthField(
              label: 'Nomor telepon',
              hint: '',
              helperText: 'Gunakan nomor Indonesia yang diawali 08 atau +62.',
              controller: _phone,
              validator: AuthValidators.phone,
              serverError: _serverErrors['phone'],
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
            ),
            const SizedBox(height: 24),
            AuthField(
              label: 'Kata sandi',
              hint: '',
              helperText: 'Panjang kata sandi: minimal 8 karakter.',
              controller: _password,
              validator: AuthValidators.password,
              serverError: _serverErrors['password'],
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
            ),
            const SizedBox(height: 24),
            AuthField(
              label: 'Konfirmasi kata sandi',
              hint: 'Ulangi kata sandi kamu',
              controller: _confirmation,
              validator: _validateConfirmation,
              serverError: _serverErrors['password_confirmation'],
              isPassword: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            AuthNotice(_notice),
            if (_notice != null && _canRetry)
              TextButton(
                  onPressed: _submitting ? null : _submit,
                  child: const Text('Coba lagi')),
            AuthSubmitButton(
              loading: _submitting,
              onSubmit: _submit,
              label: 'Buat akun',
            ),
            const SizedBox(height: 20),
            AuthSwitch(
              prompt: 'Sudah punya akun?',
              label: 'Masuk',
              onPressed: () => openAuthScreen(context, SignInScreen.routeName),
            ),
          ],
        ),
      ),
    );
  }
}
