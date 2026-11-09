import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants.dart';
import '../../../helper/display_format.dart';
import '../../../helper/global_state.dart';
import '../../../models/Cart.dart';
import '../../details/components/rental_quantity_selector.dart';

class CartCard extends StatelessWidget {
  const CartCard({super.key, required this.cart});
  final Cart cart;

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

  Future<void> _editDates(BuildContext context) async {
    final today = Cart.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
        context: context,
        helpText: 'Ubah periode sewa',
        saveText: 'Simpan',
        confirmText: 'Simpan',
        cancelText: 'Batal',
        firstDate: today,
        lastDate: DateTime(today.year + 5, 12, 31),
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

  Future<void> _remove(BuildContext context) async {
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
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Hapus')),
                ]));
    if (!context.mounted || confirmed != true) return;
    context.read<GlobalState>().removeCartItem(cart.id);
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: CampnesiaColors.surface,
            border: Border.all(color: CampnesiaColors.border),
            borderRadius: BorderRadius.circular(12)),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: 64,
                height: 72,
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: cart.product.images.isEmpty
                        ? const Icon(Icons.image_outlined)
                        : Image.network(cart.product.images.first,
                            fit: BoxFit.cover,
                            semanticLabel: cart.product.title,
                            errorBuilder: (_, __, ___) => const Icon(
                                Icons.image_not_supported_outlined)))),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(cart.product.title,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(cart.product.category,
                      style: Theme.of(context).textTheme.bodySmall),
                  Text('${rupiah(cart.dailyRate)} / hari',
                      style: const TextStyle(color: CampnesiaColors.primary)),
                ])),
          ]),
          const SizedBox(height: 12),
          Text('${shortDate(cart.startDate)} – ${shortDate(cart.endDate)}'),
          Text(
              '${cart.numOfItem} unit × ${cart.rentalDays} hari × ${rupiah(cart.dailyRate)}'),
          if (cart.isExpired(DateTime.now()))
            const Text('Perbarui tanggal mulai yang sudah lewat.',
                style: TextStyle(color: CampnesiaColors.error)),
          const SizedBox(height: 12),
          RentalQuantitySelector(
              quantity: cart.numOfItem,
              maxQuantity: cart.product.stock,
              onChanged: (quantity) => _change(
                  context,
                  () => context
                      .read<GlobalState>()
                      .updateCartQuantity(cart.id, quantity))),
          const Divider(height: 24),
          Text('Subtotal ${rupiah(cart.subtotal)}',
              key: ValueKey('subtotal-${cart.id}'),
              style: Theme.of(context).textTheme.titleMedium),
          Wrap(spacing: 12, runSpacing: 4, children: [
            TextButton.icon(
                onPressed: () => _editDates(context),
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text('Ubah periode')),
            TextButton.icon(
                onPressed: () => _remove(context),
                style: TextButton.styleFrom(
                    foregroundColor: CampnesiaColors.error),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus alat')),
          ]),
        ]),
      );
}
