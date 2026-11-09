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
        title: const Text('Ubah Profil'),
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
                          Text(widget.user.email,
                              style: const TextStyle(
                                  color: CampnesiaColors.muted)),
                          const SizedBox(height: 24),
                          TextFormField(
                              controller: _name,
                              enabled: !_busy,
                              maxLength: 100,
                              decoration: InputDecoration(
                                  labelText: 'Nama lengkap',
                                  errorText: _fieldErrors['name']),
                              validator: AuthValidators.name,
                              textInputAction: TextInputAction.next,
                              onChanged: (_) => setState(() {
                                    _fieldErrors.remove('name');
                                    _error = null;
                                  })),
                          const SizedBox(height: 20),
                          TextFormField(
                              controller: _phone,
                              enabled: !_busy,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                  labelText: 'Nomor telepon',
                                  errorText: _fieldErrors['phone']),
                              validator: AuthValidators.phone,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _save(),
                              onChanged: (_) => setState(() {
                                    _fieldErrors.remove('phone');
                                    _error = null;
                                  })),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            Semantics(
                                liveRegion: true,
                                child: Text(_error!,
                                    style: const TextStyle(
                                        color: CampnesiaColors.error)))
                          ],
                        ])))),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(_busy ? 'Menyimpan…' : 'Simpan perubahan'))
        ],
      ));
}
