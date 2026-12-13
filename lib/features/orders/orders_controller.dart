import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../data/repositories/interfaces/order_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../notifications/notifications_controller.dart';

class OrdersController extends AsyncNotifier<List<Order>> {
  OrderRepository get _repo => ref.read(orderRepositoryProvider);

  @override
  Future<List<Order>> build() => _repo.fetchOrders();

  List<Order> get _current => state.asData?.value ?? const [];

  Future<Order> placeOrder({
    required Product product,
    required double quantity,
    required String address,
    required String note,
    required double deliveryFee,
  }) async {
    final user = ref.read(authControllerProvider);
    final now = DateTime.now();
    final order = Order(
      id: 'o${now.millisecondsSinceEpoch % 100000}',
      productId: product.id,
      productName: product.name,
      productImage: product.primaryImage,
      unit: product.unit,
      quantity: quantity,
      unitPrice: product.price,
      buyerId: AppConstants.currentUserId,
      buyerName: user?.name ?? 'আপনি',
      buyerPhone: user?.phone ?? '',
      sellerId: product.sellerId,
      sellerName: product.sellerName,
      status: OrderStatus.pending,
      createdAt: now,
      history: [OrderEvent(OrderStatus.pending, now)],
      deliveryAddress: address,
      deliveryFee: deliveryFee,
      note: note,
    );
    final saved = await _repo.placeOrder(order);
    state = AsyncData([saved, ..._current]);
    await ref.read(notificationsControllerProvider.notifier).push(
          title: 'অর্ডার পাঠানো হয়েছে',
          body:
              '"${product.name}" এর জন্য আপনার অর্ডার (${Bn.currency(saved.total)}) বিক্রেতার কাছে পাঠানো হয়েছে।',
          type: NotificationType.order,
          route: '/order/${saved.id}',
        );
    return saved;
  }

  Future<void> updateStatus(String orderId, OrderStatus status) async {
    final updated = await _repo.updateStatus(orderId, status);
    state = AsyncData([
      for (final o in _current) o.id == orderId ? updated : o,
    ]);
    final isMine = updated.buyerId == AppConstants.currentUserId;
    await ref.read(notificationsControllerProvider.notifier).push(
          title: 'অর্ডারের অবস্থা: ${status.label}',
          body: isMine
              ? 'আপনার অর্ডার ${Bn.digits(updated.code)} এখন "${status.label}"।'
              : 'অর্ডার ${Bn.digits(updated.code)} "${status.label}" করা হয়েছে।',
          type: NotificationType.order,
          route: '/order/${updated.id}',
        );
  }
}

final ordersControllerProvider =
    AsyncNotifierProvider<OrdersController, List<Order>>(OrdersController.new);

final purchasesProvider = Provider<AsyncValue<List<Order>>>((ref) => ref
    .watch(ordersControllerProvider)
    .whenData((l) =>
        l.where((o) => o.buyerId == AppConstants.currentUserId).toList()));

final salesProvider = Provider<AsyncValue<List<Order>>>((ref) => ref
    .watch(ordersControllerProvider)
    .whenData((l) =>
        l.where((o) => o.sellerId == AppConstants.currentUserId).toList()));

final orderByIdProvider = Provider.family<Order?, String>((ref, id) {
  final list = ref.watch(ordersControllerProvider).asData?.value ?? [];
  for (final o in list) {
    if (o.id == id) return o;
  }
  return null;
});
