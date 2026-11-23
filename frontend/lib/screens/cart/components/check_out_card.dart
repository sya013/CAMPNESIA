import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../components/price_text.dart';
import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';

class CheckoutCard extends StatelessWidget {
  const CheckoutCard(
      {super.key,
      required this.onSubmit,
      required this.canSubmit,
      this.disabledReason});
  final VoidCallback onSubmit;
  final bool canSubmit;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GlobalState>();
    return DecoratedBox(
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
              top: BorderSide(color: Theme.of(context).colorScheme.outline))),
      child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .45),
            child: SingleChildScrollView(
                padding: context.layout.pagePadding,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: context.layout.space(4),
                          children: [
                            const Text('Bayar sekarang'),
                            PriceText(
                                rupiah(state.fullPayment
                                    ? state.cartTotal
                                    : state.minimumDp),
                                key: const Key('checkout-due-now'),
                                style: Theme.of(context).textTheme.titleLarge),
                          ]),
                      if (!state.fullPayment)
                        Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: context.layout.space(4),
                            children: [
                              Text('Sisanya',
                                  style: Theme.of(context).textTheme.bodySmall),
                              PriceText(rupiah(state.remainingAfterMinimumDp),
                                  key: const Key('checkout-remaining'),
                                  style: Theme.of(context).textTheme.bodySmall),
                            ]),
                      SizedBox(height: context.layout.space(3)),
                      FilledButton(
                          onPressed: canSubmit && !state.isSubmitting
                              ? onSubmit
                              : null,
                          child: state.isSubmitting
                              ? Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: context.layout.space(3),
                                  children: [
                                      SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant)),
                                      const Text('Membuat pesanan…'),
                                    ])
                              : const Text('Lanjut ke pembayaran')),
                      if (state.isSubmitting || !canSubmit)
                        Text(
                            state.isSubmitting
                                ? 'Tunggu hingga pengajuan selesai.'
                                : disabledReason ??
                                    'Periksa kembali keranjang.',
                            style: Theme.of(context).textTheme.bodySmall),
                    ])),
          )),
    );
  }
}
