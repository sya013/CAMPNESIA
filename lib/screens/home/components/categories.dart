import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';

const equipmentCategories = [
  ('Semua', Icons.grid_view_outlined),
  ('Tenda', Icons.holiday_village_outlined),
  ('Carrier', Icons.backpack_outlined),
  ('Aksesori', Icons.outdoor_grill_outlined),
  ('Perlengkapan Tidur', Icons.bed_outlined),
];

class Categories extends StatelessWidget {
  const Categories({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final category in equipmentCategories)
        ChoiceChip(
          label: Text(category.$1),
          avatar: Icon(category.$2,
              size: 18,
              color: state.selectedCategory == category.$1
                  ? CampnesiaColors.primary
                  : CampnesiaColors.muted),
          selected: state.selectedCategory == category.$1,
          showCheckmark: false,
          onSelected: (_) => state.setSelectedCategory(category.$1),
        ),
    ]);
  }
}
