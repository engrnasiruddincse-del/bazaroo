import '../../models/order.dart';

abstract class OrderRepository {
  /// Orders where the current user is buyer or seller.
  Future<List<Order>> fetchOrders();
  Future<Order> placeOrder(Order order);
  Future<Order> updateStatus(String orderId, OrderStatus status,
      {String? courierSlip});
  Future<Order> rate(String orderId, int stars, String review);
}
