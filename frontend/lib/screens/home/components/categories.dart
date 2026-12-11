import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/global_state.dart';

class Categories extends StatelessWidget {
  const Categories({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in state.productCategories)
          ChoiceChip(
            label: Text(label == 'Semua' ? 'Semua alat' : label),
            labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: state.selectedCategory == label
                  ? CampnesiaColors.surface
                  : CampnesiaColors.text,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            selected: state.selectedCategory == label,
            showCheckmark: false,
            onSelected: (_) => state.setSelectedCategory(label),
          ),
      ],
    );
  }
}
