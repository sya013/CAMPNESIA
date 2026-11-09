import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';

class SpecialOffers extends StatelessWidget {
  const SpecialOffers({super.key, required this.onCategory});
  final ValueChanged<String> onCategory;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    final cards = <Widget>[];
    for (final item in [
      (
        'Tenda',
        'Ruang istirahat di alam',
        'Temukan tenda untuk rencana bermalammu.'
      ),
      (
        'Carrier',
        'Bawa kebutuhan perjalanan',
        'Pilih kapasitas yang sesuai bawaanmu.'
      ),
    ]) {
      final products =
          state.products.where((p) => p.category == item.$1).toList();
      if (products.isEmpty) continue;
      final price =
          products.map((p) => p.price).reduce((a, b) => a < b ? a : b);
      cards.add(Material(
        color: CampnesiaColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: CampnesiaColors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onCategory(item.$1),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                  item.$1 == 'Tenda'
                      ? Icons.holiday_village_outlined
                      : Icons.backpack_outlined,
                  color: CampnesiaColors.primary,
                  size: 28),
              const SizedBox(width: 16),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.$2,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(item.$3,
                        style: const TextStyle(
                            color: CampnesiaColors.muted, height: 1.5)),
                    const SizedBox(height: 12),
                    Text('Mulai ${rupiah(price)} / hari',
                        style: const TextStyle(
                            color: CampnesiaColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ])),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward,
                  size: 18, color: CampnesiaColors.primary),
            ]),
          ),
        ),
      ));
    }
    return LayoutBuilder(builder: (context, bounds) {
      if (bounds.maxWidth < 700) {
        return Column(children: [
          for (final card in cards)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: card)
        ]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 20),
          Expanded(child: cards[i]),
        ],
      ]);
    });
  }
}
