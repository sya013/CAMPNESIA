import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/auth_controller.dart';
import '../../../auth/auth_repository.dart';
import '../../auth/components/auth_field.dart';
import '../../auth/components/auth_scaffold.dart';
import '../../auth/components/auth_style.dart';
import '../../auth/components/auth_submit_button.dart';
import '../../init_screen.dart';
import '../../sign_up/sign_up_screen.dart';

class SignForm extends StatefulWidget {
  const SignForm({super.key, this.registeredEmail});
  final String? registeredEmail;

  @override
  State<SignForm> createState() => _SignFormState();
}

class _SignFormState extends State<SignForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _notice;
  bool _submitting = false;
  bool _retryingRestore = false;
  int _actionRevision = 0;

  @override
  void initState() {
    super.initState();
    if (widget.registeredEmail != null) _email.text = widget.registeredEmail!;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _notice = null);
    if (!_formKey.currentState!.validate()) return;
    _actionRevision++;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      await context.read<AuthController>().signIn(_email.text, _password.text);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        InitScreen.routeName,
        (route) => false,
      );
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _notice = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _retryRestore() async {
    if (_retryingRestore || _submitting) return;
    final auth = context.read<AuthController>();
    if (!auth.canRetrySessionRestore) return;
    final revision = ++_actionRevision;
    setState(() {
      _retryingRestore = true;
      _notice = null;
    });
    try {
      await auth.retrySessionRestore();
      if (!mounted || revision != _actionRevision || !auth.isSignedIn) return;
      Navigator.pushNamedAndRemoveUntil(
          context, InitScreen.routeName, (route) => false);
    } finally {
      if (mounted) setState(() => _retryingRestore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: () {
        if (_notice != null) setState(() => _notice = null);
      },
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.registeredEmail != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Semantics(
                  liveRegion: true,
                  child: const Text('Akun berhasil dibuat. Silakan masuk.',
                      style: TextStyle(color: AuthStyle.ink, height: 1.5)),
                ),
              ),
            AuthNotice(auth.startupNotice),
            if (auth.canRetrySessionRestore || _retryingRestore)
              TextButton(
                onPressed: _retryingRestore || _submitting ? null : _retryRestore,
                child: Text(_retryingRestore
                    ? 'Memulihkan sesi...'
                    : 'Coba pulihkan sesi'),
              ),
            AuthField(
              label: 'Email',
              hint: 'nama@email.com',
              controller: _email,
              validator: AuthValidators.email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
            ),
            const SizedBox(height: 24),
            AuthField(
              label: 'Kata sandi',
              hint: 'Masukkan kata sandi',
              controller: _password,
              validator: AuthValidators.password,
              isPassword: true,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            AuthNotice(_notice),
            AuthSubmitButton(
              loading: _submitting,
              onSubmit: _submit,
              label: 'Masuk',
            ),
            const SizedBox(height: 20),
            AuthSwitch(
              prompt: 'Belum punya akun?',
              label: 'Daftar akun',
              onPressed: () => openAuthScreen(context, SignUpScreen.routeName),
            ),
          ],
        ),
      ),
    );
  }
}
