import 'package:flutter/material.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../components/price_text.dart';

class PaymentChoice extends StatelessWidget {
  const PaymentChoice({
    super.key,
    required this.full,
    required this.total,
    required this.dp,
    required this.onChanged,
    this.disabledReason = 'Tunggu hingga pengajuan selesai.',
  });
  final bool full;
  final int total, dp;
  final ValueChanged<bool>? onChanged;
  final String disabledReason;

  Widget _optionDetails(BuildContext context, bool value) => LayoutBuilder(
    builder: (context, bounds) {
      final stacked =
          bounds.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 20;
      final amount = PriceText(
        rupiah(value ? total : dp),
        style: Theme.of(context).textTheme.titleMedium,
        textAlign: TextAlign.end,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                full == value
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value ? 'Bayar penuh' : 'DP 50%',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (!stacked) ...[const SizedBox(width: 12), amount],
            ],
          ),
          if (!value) ...[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(
                'Pelunasan sebelum ambil alat.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          if (stacked) ...[const SizedBox(height: 8), amount],
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final value in [true, false])
        Padding(
          padding: EdgeInsets.only(bottom: context.layout.space(3)),
          child: Semantics(
            selected: full == value,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: full == value
                    ? Theme.of(context).colorScheme.secondary
                    : Theme.of(context).colorScheme.surface,
                side: BorderSide(
                  color: full == value
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: context.layout.controlRadius,
                ),
              ),
              onPressed: onChanged == null ? null : () => onChanged!(value),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.layout.space(2),
                ),
                child: _optionDetails(context, value),
              ),
            ),
          ),
        ),
      if (onChanged == null)
        Text(disabledReason, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
