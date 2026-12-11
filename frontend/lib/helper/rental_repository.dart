import '../models/cart.dart';
import '../models/order.dart';
import '../models/pickup_info.dart';

import 'dart:typed_data';

abstract interface class RentalRepository {
  Future<List<Order>> loadOrders();
  Future<Order> submitOrder(
    List<Cart> items,
    String requestKey, {
    bool fullPayment = true,
  });
}

abstract interface class PaymentRepository {
  Future<Order> loadOrder(String id);
  Future<Order> submitPayment(
    String orderId,
    int amount,
    Uint8List proof,
    String filename,
    String requestKey, {
    void Function(int sent, int total)? onProgress,
  });
}

abstract interface class PickupInfoRepository {
  Future<PickupInfo> loadPickupInfo();
}

abstract interface class NotificationRepository {
  Future<Map<String, dynamic>> loadNotifications({int page = 1});
  Future<int> unreadNotificationCount();
  Future<void> readNotification(String id);
}
