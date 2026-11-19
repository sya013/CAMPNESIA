import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/auth_controller.dart';
import '../../../auth/auth_repository.dart';
import '../../../constants.dart';
import '../../auth/components/auth_field.dart';

class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.user});
  final AuthUser user;
  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  bool _busy = false;
  String? _error;
  bool _canRetry = false;
  Map<String, String> _fieldErrors = {};
  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _fieldErrors = {};
    });
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await context
          .read<AuthController>()
          .updateProfile(ProfileInput(name: _name.text, phone: _phone.text));
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _fieldErrors = error.fieldErrors;
          _canRetry = error.canRetry;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: const Text('Ubah profil'),
        content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
                child: Form(
                    key: _form,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Email',
                              style: Theme.of(context).textTheme.bodySmall),
                          SelectableText(widget.user.email),
                          Text('Email tidak bisa diubah.',
                              style: Theme.of(context).textTheme.bodySmall),
                          SizedBox(height: context.layout.space(6)),
                          Text('Nama lengkap',
                              style: Theme.of(context).textTheme.bodySmall),
                          SizedBox(height: context.layout.space(2)),
                          Semantics(
                              label: 'Nama lengkap',
                              child: TextFormField(
                                  controller: _name,
                                  enabled: !_busy,
                                  maxLength: 100,
                                  buildCounter: (context,
                                          {required currentLength,
                                          required isFocused,
                                          required maxLength}) =>
                                      currentLength >= 90
                                          ? Text('$currentLength/$maxLength',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall)
                                          : null,
                                  errorBuilder: (context, error) => Text(error,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error)),
                                  validator: (value) =>
                                      _fieldErrors['name'] ??
                                      AuthValidators.name(value),
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {
                                        _fieldErrors.remove('name');
                                        _error = null;
                                      }))),
                          SizedBox(height: context.layout.space(5)),
                          Text('Nomor telepon',
                              style: Theme.of(context).textTheme.bodySmall),
                          SizedBox(height: context.layout.space(2)),
                          Semantics(
                              label: 'Nomor telepon',
                              child: TextFormField(
                                  controller: _phone,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.phone,
                                  errorBuilder: (context, error) => Text(error,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error)),
                                  validator: (value) =>
                                      _fieldErrors['phone'] ??
                                      AuthValidators.phone(value),
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _save(),
                                  onChanged: (_) => setState(() {
                                        _fieldErrors.remove('phone');
                                        _error = null;
                                      }))),
                          SizedBox(height: context.layout.space(2)),
                          Text(
                              'Gunakan nomor Indonesia yang diawali 08 atau +62.',
                              style: Theme.of(context).textTheme.bodySmall),
                          if (_busy)
                            Text('Tunggu hingga perubahan selesai disimpan.',
                                style: Theme.of(context).textTheme.bodySmall),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            Semantics(
                                liveRegion: true,
                                child: Text(_error!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error)))
                          ],
                        ])))),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy
                  ? 'Menyimpan…'
                  : _error != null && _canRetry
                      ? 'Coba lagi'
                      : 'Simpan perubahan'))
        ],
      ));
}
