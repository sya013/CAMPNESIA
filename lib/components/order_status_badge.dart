import 'package:flutter/material.dart';
import '../constants.dart';
import '../models/order.dart';

OrderTone orderTone(Order order) {
  if (order.status == OrderStatus.completed) return OrderTone.completed;
  if (order.status == OrderStatus.cancelled) return OrderTone.cancelled;
  if (order.status == OrderStatus.rented) return OrderTone.rented;
  if (order.paymentStatus == 'review') return OrderTone.reviewing;
  if (order.paymentStatus == 'expired') return OrderTone.cancelled;
  if (order.lastProofRejected) return OrderTone.rejected;
  if (order.isReady) return OrderTone.ready;
  return OrderTone.awaitingPayment;
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.label, required this.tone});
  final String label;
  final OrderTone tone;
  @override
  Widget build(BuildContext context) {
    final pair = Theme.of(context).extension<OrderStatusColors>()![tone];
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: context.layout.space(3),
          vertical: context.layout.space(2)),
      decoration: BoxDecoration(
          color: pair.background, borderRadius: context.layout.controlRadius),
      child: Text(label,
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: pair.foreground)),
    );
  }
}
