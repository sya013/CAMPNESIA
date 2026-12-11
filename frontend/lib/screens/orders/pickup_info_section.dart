import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../components/data_state.dart';
import '../../constants.dart';
import '../../helper/global_state.dart';
import '../../models/pickup_info.dart';

class PickupInfoSection extends StatefulWidget {
  const PickupInfoSection({super.key});
  @override
  State<PickupInfoSection> createState() => _PickupInfoSectionState();
}

class _PickupInfoSectionState extends State<PickupInfoSection> {
  PickupInfo? _info;
  bool _loading = true;
  String? _error;

  String _formatHours(String hours) => hours
      .replaceFirst(
        RegExp(r'^Senin\s*[-–]\s*Minggu\b', caseSensitive: false),
        'Setiap hari',
      )
      .replaceAll(RegExp(r'\s+WIB\b', caseSensitive: false), '\u00a0WIB');
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = context.read<GlobalState>().pickupInfoRepository;
    if (repo == null) {
      setState(() {
        _loading = false;
        _error = 'Info pengambilan belum terhubung.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final info = await repo.loadPickupInfo();
      if (mounted) setState(() => _info = info);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Info pengambilan belum dapat dimuat.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AppLoadingState(label: 'Memuat info pengambilan…');
    }
    if (_error != null) return AppErrorState(message: _error!, onRetry: _load);
    final info = _info;
    if (info == null || info.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.layout.space(4)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(context.layout.space(4)),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 22,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Info pengambilan',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Campnesia', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 18),
            if (info.address != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Alamat',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          info.address!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin alamat pengambilan',
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: info.address!),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Alamat pengambilan disalin'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            if (info.hours != null) ...[
              const SizedBox(height: 16),
              Text(
                'Jam operasional',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _formatHours(info.hours!),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (info.contact != null) ...[
              const SizedBox(height: 16),
              if (info.address == null && info.hours == null)
                const Text('Hubungi admin untuk info pengambilan'),
              SelectableText('Kontak admin: ${info.contact}'),
            ],
          ],
        ),
      ),
    );
  }
}
