import '../models/Cart.dart';
import '../models/Order.dart';

abstract interface class RentalRepository {
  Future<List<Order>> loadOrders();
  Future<Order> submitOrder(List<Cart> items, String requestKey);
}
