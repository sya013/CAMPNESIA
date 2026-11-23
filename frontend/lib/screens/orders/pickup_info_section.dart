import 'package:flutter/material.dart';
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Info pengambilan',
              style: Theme.of(context).textTheme.titleLarge),
          if (info.address != null) Text('Alamat: ${info.address}'),
          if (info.hours != null) Text('Jam operasional: ${info.hours}'),
          if (info.notes != null) Text('Catatan: ${info.notes}'),
          if (info.contact != null) ...[
            if (info.address == null &&
                info.hours == null &&
                info.notes == null)
              const Text('Hubungi admin untuk info pengambilan'),
            SelectableText('Kontak admin: ${info.contact}'),
          ],
        ]));
  }
}
