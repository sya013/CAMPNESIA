import 'package:flutter/material.dart';
import '../constants.dart';

class AppLoadingState extends StatelessWidget {
  const AppLoadingState({super.key, this.label = 'Memuat data…'});
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: context.layout.pagePadding,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(semanticsLabel: label),
            SizedBox(height: context.layout.space(3)),
            Text(label, textAlign: TextAlign.center),
          ]),
        ),
      );
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.description,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String title, description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(
            vertical: context.layout.space(10),
            horizontal: context.layout.space(4)),
        child: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon,
                size: 40,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            SizedBox(height: context.layout.space(5)),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: context.layout.space(3)),
            Text(description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: context.layout.space(6)),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ]),
        )),
      );
}

class AppErrorState extends StatefulWidget {
  const AppErrorState(
      {super.key, required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  State<AppErrorState> createState() => _AppErrorStateState();
}

class _AppErrorStateState extends State<AppErrorState> {
  bool _busy = false;
  String? _retryError;

  Future<void> _retry() async {
    setState(() {
      _busy = true;
      _retryError = null;
    });
    try {
      await widget.onRetry();
    } catch (_) {
      if (mounted) {
        setState(() => _retryError = 'Data belum dapat dimuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppEmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Data belum dapat dimuat',
              description: _retryError ?? widget.message),
          OutlinedButton(
              onPressed: _busy ? null : _retry,
              child: Text(_busy ? 'Mencoba lagi…' : 'Coba lagi')),
          if (_busy)
            const AppLoadingState(label: 'Sedang mencoba memuat ulang data.'),
        ]),
      );
}
