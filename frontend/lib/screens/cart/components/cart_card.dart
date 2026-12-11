import 'package:flutter/material.dart';
import '../../../components/price_text.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';
import '../../../models/cart.dart';
import '../../details/components/rental_quantity_selector.dart';

class CartCard extends StatelessWidget {
  const CartCard(
      {super.key,
      required this.cart,
      this.enabled = true,
      this.availableQuantity,
      this.checking = false});
  final Cart cart;
  final int? availableQuantity;
  final bool checking;
  final bool enabled;

  void _change(BuildContext context, VoidCallback update) {
    try {
      update();
    } on ArgumentError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message.toString())));
    } on StateError catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> editDates(BuildContext context) async {
    final today = Cart.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
        context: context,
        helpText: 'Ubah periode sewa',
        saveText: 'Simpan',
        confirmText: 'Simpan',
        cancelText: 'Batal',
        firstDate: today,
        lastDate: DateTime(today.year + 1, today.month, today.day),
        initialDateRange: cart.isExpired(today)
            ? null
            : DateTimeRange(start: cart.startDate, end: cart.endDate));
    if (!context.mounted || range == null) return;
    _change(
        context,
        () => context
            .read<GlobalState>()
            .updateCartDates(cart.id, range.start, range.end));
  }

  Future<void> remove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
                title: const Text('Hapus alat?'),
                content: Text('Hapus ${cart.product.title} dari keranjang?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Batal')),
                  TextButton(
                      style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error),
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Hapus')),
                ]));
    if (!context.mounted || confirmed != true) return;
    context.read<GlobalState>().removeCartItem(cart.id);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(context.layout.space(4)),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: context.layout.cardRadius),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 64,
                height: 72,
                child: ClipRRect(
                    borderRadius: context.layout.cardRadius,
                    child: cart.product.images.isEmpty
                        ? const Icon(Icons.image_outlined)
                        : Image.network(cart.product.images.first,
                            webHtmlElementStrategy:
                                WebHtmlElementStrategy.fallback,
                            fit: BoxFit.cover,
                            semanticLabel: cart.product.title,
                            errorBuilder: (_, __, ___) => const Icon(
                                Icons.image_not_supported_outlined)))),
            SizedBox(width: context.layout.space(3)),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(cart.product.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(cart.product.category,
                      style: Theme.of(context).textTheme.bodySmall),
                  PriceText('${rupiah(cart.dailyRate)} / hari',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.primary)),
                ])),
          ]),
          SizedBox(height: context.layout.space(3)),
          Text(dateRange(cart.startDate, cart.endDate)),
          PriceText(
              '${cart.numOfItem} unit × ${cart.rentalDays} hari × ${rupiah(cart.dailyRate)}'),
          if (cart.isExpired(DateTime.now()))
            Text('Perbarui tanggal ambil yang sudah lewat.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error)),
          SizedBox(height: context.layout.space(3)),
          if (checking)
            const Text('Ketersediaan sedang diperiksa…')
          else if (availableQuantity != null)
            Text(availableQuantity == 0
                ? 'Alat tidak tersedia pada periode ini.'
                : 'Tersedia $availableQuantity unit pada tanggal ini'),
          if (availableQuantity != null && cart.numOfItem > availableQuantity!)
            const Text(
                'Jumlah melebihi ketersediaan. Kurangi jumlah atau ubah periode.'),
          RentalQuantitySelector(
              quantity: cart.numOfItem,
              maxQuantity: availableQuantity ?? cart.product.stock,
              enabled: enabled &&
                  !checking &&
                  availableQuantity != null &&
                  availableQuantity! > 0,
              disabledReason: !enabled
                  ? 'Tunggu hingga pengajuan selesai.'
                  : checking
                      ? 'Tunggu pemeriksaan ketersediaan.'
                      : 'Ubah periode atau coba lagi pemeriksaan stok.',
              onChanged: (quantity) => _change(
                  context,
                  () => context
                      .read<GlobalState>()
                      .updateCartQuantity(cart.id, quantity))),
          SizedBox(height: context.layout.space(6)),
          PriceText('Subtotal ${rupiah(cart.subtotal)}',
              key: ValueKey('subtotal-${cart.id}'),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontFamily: CampnesiaTypography.family)),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextButton.icon(
                onPressed: enabled ? () => editDates(context) : null,
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text('Ubah periode')),
            SizedBox(height: context.layout.space(4)),
            TextButton.icon(
                onPressed: enabled ? () => remove(context) : null,
                style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus alat')),
          ]),
        ]),
      );
}
