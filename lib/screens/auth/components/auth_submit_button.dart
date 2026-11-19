import 'package:flutter/material.dart';

import 'auth_style.dart';

/// Shows progress only while the supplied action is actually pending.
/// UI-only forms finish immediately; no artificial network delay is added.
class AuthSubmitButton extends StatefulWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.onSubmit,
    this.loading = false,
  });

  final String label;
  final Future<void> Function() onSubmit;
  final bool loading;

  @override
  State<AuthSubmitButton> createState() => _AuthSubmitButtonState();
}

class _AuthSubmitButtonState extends State<AuthSubmitButton> {
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Permintaan belum dapat diproses. Silakan coba lagi.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _busy || widget.loading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        Semantics(
          liveRegion: busy,
          child: ElevatedButton(
            style: AuthStyle.primaryButton(context),
            onPressed: busy ? null : _submit,
            child: busy
                ? Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      ExcludeSemantics(
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const Text('Memproses…'),
                    ],
                  )
                : Text(widget.label),
          ),
        ),
        if (busy)
          Text('Tunggu hingga proses selesai.',
              style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
