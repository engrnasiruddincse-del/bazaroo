import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_activity.dart';
import '../../models/order.dart';
import '../interfaces/order_repository.dart';

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._storage);
  final LocalStorage _storage;

  List<Order> _load() {
    final raw = _storage.getJson(LocalStorage.kOrders);
    if (raw is List) {
      return raw
          .map((e) => Order.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final seed = seedOrders();
    _save(seed);
    return seed;
  }

  Future<void> _save(List<Order> orders) => _storage.setJson(
      LocalStorage.kOrders, orders.map((o) => o.toJson()).toList());

  @override
  Future<List<Order>> fetchOrders() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _load()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Order> placeOrder(Order order) async {
    await Future.delayed(const Duration(milliseconds: 700));
    await _save(_load()..insert(0, order));
    return order;
  }

  @override
  Future<Order> updateStatus(String orderId, OrderStatus status,
          {String? courierSlip,
          String? cancelReason,
          String? cancelledBy}) =>
      _change(
      orderId,
      (o) => o.copyWith(
            status: status,
            courierSlip: courierSlip,
            cancelReason: cancelReason,
            cancelledBy: cancelledBy,
            history: [...o.history, OrderEvent(status, DateTime.now())],
          ));

  @override
  Future<Order> rate(String orderId, int stars, String review) =>
      _change(orderId, (o) => o.copyWith(rating: stars, review: review));

  Future<Order> _change(String orderId, Order Function(Order) edit) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final orders = _load();
    final i = orders.indexWhere((o) => o.id == orderId);
    if (i < 0) throw const AppFailure('অর্ডারটি খুঁজে পাওয়া যায়নি।');
    final updated = edit(orders[i]);
    orders[i] = updated;
    await _save(orders);
    return updated;
  }
}
