import 'package:flutter/material.dart';
import '../../../constants.dart';

/// Controlled input: the parent owns the quantity used in every estimate.
class RentalQuantitySelector extends StatelessWidget {
  const RentalQuantitySelector(
      {super.key,
      required this.quantity,
      required this.maxQuantity,
      required this.onChanged,
      this.enabled = true,
      this.disabledReason,
      this.limitLabel = 'Jumlah sudah mencapai stok alat.'});
  final bool enabled;
  final String? disabledReason;
  final String limitLabel;
  final int quantity, maxQuantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          const Text('Jumlah unit'),
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton.outlined(
                tooltip: 'Kurangi jumlah',
                onPressed: enabled && quantity > 1
                    ? () => onChanged(quantity - 1)
                    : null,
                icon: const Icon(Icons.remove)),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Semantics(
                    liveRegion: true,
                    label: 'Jumlah $quantity unit',
                    child: Text('$quantity',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontFamily: CampnesiaTypography.family)))),
            IconButton.outlined(
                tooltip: 'Tambah jumlah',
                onPressed: enabled && quantity < maxQuantity
                    ? () => onChanged(quantity + 1)
                    : null,
                icon: const Icon(Icons.add)),
          ]),
          if (!enabled && disabledReason != null)
            Text(disabledReason!, style: Theme.of(context).textTheme.bodySmall),
          if (enabled && quantity <= 1)
            Text('Jumlah minimal 1 unit.',
                style: Theme.of(context).textTheme.bodySmall),
          if (enabled && quantity >= maxQuantity)
            Text(limitLabel, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
