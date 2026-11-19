import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../helper/global_state.dart';

class Categories extends StatelessWidget {
  const Categories({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final label in state.productCategories)
          Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: state.selectedCategory == label
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                selected: state.selectedCategory == label,
                showCheckmark: false,
                onSelected: (_) => state.setSelectedCategory(label),
              )),
      ]),
    );
  }
}
