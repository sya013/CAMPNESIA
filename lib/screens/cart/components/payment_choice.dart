import 'package:flutter/material.dart';
import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../components/price_text.dart';

class PaymentChoice extends StatelessWidget {
  const PaymentChoice(
      {super.key,
      required this.full,
      required this.total,
      required this.dp,
      required this.onChanged});
  final bool full;
  final int total, dp;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                              : Theme.of(context).colorScheme.outline),
                      shape: RoundedRectangleBorder(
                          borderRadius: context.layout.controlRadius)),
                  onPressed: onChanged == null ? null : () => onChanged!(value),
                  child: Padding(
                      padding: EdgeInsets.symmetric(
                          vertical: context.layout.space(2)),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Icon(full == value
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off),
                              SizedBox(width: context.layout.space(3)),
                              Expanded(
                                  child: Text(value ? 'Bayar penuh' : 'DP 50%'))
                            ]),
                            PriceText(rupiah(value ? total : dp),
                                textAlign: TextAlign.end),
                          ])),
                )),
          ),
        if (onChanged == null)
          Text('Tunggu hingga pengajuan selesai.',
              style: Theme.of(context).textTheme.bodySmall),
      ]);
}
