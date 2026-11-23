import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../components/data_state.dart';
import '../../../components/product_grid.dart';
import '../../../constants.dart';
import '../../../helper/global_state.dart';
import 'equipment_checklist.dart';

class DestinationRecommendations extends StatefulWidget {
  const DestinationRecommendations(
      {super.key, this.showEquipmentSelection = false});
  final bool showEquipmentSelection;

  @override
  State<DestinationRecommendations> createState() =>
      _DestinationRecommendationsState();
}

class _DestinationRecommendationsState
    extends State<DestinationRecommendations> {
  static const _destinations = {
    'gunung': 'Gunung',
    'pantai': 'Pantai',
    'piknik': 'Piknik',
  };
  String _destination = 'gunung';
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final products = state.products
        .where((product) =>
            product.recommendedFor.contains(_destination) && product.stock > 0)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Rekomendasi sesuai tujuan',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Mau ke mana? Pilih tujuan untuk melihat pilihan perlengkapan.',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final destination in _destinations.entries)
              ChoiceChip(
                label: Text(destination.value),
                selected: _destination == destination.key,
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: _destination == destination.key
                        ? CampnesiaColors.surface
                        : CampnesiaColors.text),
                showCheckmark: false,
                onSelected: (_) => setState(() {
                  _destination = destination.key;
                  _showAll = false;
                }),
              ),
          ],
        ),
        if (widget.showEquipmentSelection)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const EquipmentChecklist(),
                ),
              ),
              child: const Text('Pilih perlengkapan'),
            ),
          ),
        const SizedBox(height: 12),
        if (state.productsLoading)
          const AppLoadingState(label: 'Memuat rekomendasi...')
        else if (state.productsError != null)
          AppErrorState(
              message: state.productsError!, onRetry: state.loadProducts)
        else if (products.isEmpty)
          AppEmptyState(
            icon: Icons.backpack_outlined,
            title: 'Belum ada rekomendasi untuk ${_destinations[_destination]}',
            description: 'Coba tujuan lain atau lihat perlengkapan di Katalog.',
          )
        else ...[
          Text(
              'Sesuaikan pilihan dengan durasi dan kondisi tujuanmu. '
              'Ketersediaan alat diperiksa setelah kamu memilih tanggal.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          ProductGrid(
              products: _showAll ? products : products.take(4).toList()),
          if (products.length > 4)
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(_showAll
                  ? 'Tampilkan ringkas'
                  : 'Lihat semua rekomendasi ${_destinations[_destination]}'),
            ),
        ],
      ],
    );
  }
}
