import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/commission.dart';
import '../../core/errors/app_failure.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/app_notification.dart';
import '../../data/models/order.dart';
import '../../data/repositories/interfaces/order_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../cart/cart_controller.dart';
import '../notifications/notifications_controller.dart';
import '../products/products_controller.dart';
import '../work/jobs_controller.dart';

/// The seller's reason that leaves the cancelled goods out of stock.
const outOfStockReason = 'পণ্য শেষ হয়ে গেছে';

class OrdersController extends AsyncNotifier<List<Order>> {
  OrderRepository get _repo => ref.read(orderRepositoryProvider);

  @override
  Future<List<Order>> build() => _repo.fetchOrders();

  List<Order> get _current => state.asData?.value ?? const [];

  Future<Order> placeOrder({
    required List<CartLine> lines,
    required String address,
    required String note,
    required double deliveryFee,
    LatLng? deliveryAt,
    bool byCourier = false,
    String? vehicleId,
  }) async {
    final (:product, :quantity) = lines.first;
    await ref.read(productsControllerProvider.future);
    for (final l in lines) {
      // Someone may have bought it while this buyer was deciding.
      final now = ref.read(productByIdProvider(l.product.id)) ?? l.product;
      if (now.isActive && now.quantity >= l.quantity) continue;
      throw AppFailure(now.isActive && now.quantity > 0
          ? '"${now.name}" এখন মাত্র ${Bn.number(now.quantity)} ${now.unit} আছে। পরিমাণ কমিয়ে দিন।'
          : '"${now.name}" শেষ হয়ে গেছে।');
    }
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
      deliveryAt: deliveryAt,
      byCourier: byCourier,
      vehicleId: vehicleId,
      note: note,
      stockTaken: true,
      moreItems: [
        for (final l in lines.skip(1))
          OrderItem(
            productId: l.product.id,
            name: l.product.name,
            image: l.product.primaryImage,
            unit: l.product.unit,
            quantity: l.quantity,
            unitPrice: l.product.price,
          ),
      ],
    );
    final saved = await _repo.placeOrder(order);
    state = AsyncData([saved, ..._current]);
    await _moveStock(saved, -1);
    await ref.read(notificationsControllerProvider.notifier).push(
          title: 'অর্ডার পাঠানো হয়েছে',
          body:
              '"${product.name}"${lines.length > 1 ? ' ও আরও ${Bn.digits(lines.length - 1)}টি পণ্য' : ''} এর জন্য আপনার অর্ডার (${Bn.currency(saved.total)}) বিক্রেতার কাছে পাঠানো হয়েছে।',
          type: NotificationType.order,
          route: '/order/${saved.id}',
        );
    return saved;
  }

  /// Demo only: a made-up customer orders one of the user's products, so the
  /// selling side can be tried without a server.
  Future<void> addSampleSale() async {
    await ref.read(productsControllerProvider.future);
    final p = ref.read(myProductsProvider).where((p) => p.isActive && p.quantity > 0).firstOrNull;
    final now = DateTime.now();
    final saved = await _repo.placeOrder(Order(
      id: 'o${now.millisecondsSinceEpoch % 100000}',
      productId: p?.id ?? '',
      productName: p?.name ?? 'দেশি ডিম',
      productImage: p?.primaryImage ?? '',
      unit: p?.unit ?? 'ডজন',
      quantity: p == null || p.quantity >= 2 ? 2 : p.quantity,
      unitPrice: p?.price ?? 150,
      buyerId: 'demo_customer',
      buyerName: 'ডেমো গ্রাহক',
      buyerPhone: '01700000000',
      sellerId: AppConstants.currentUserId,
      sellerName: ref.read(authControllerProvider)?.name ?? '',
      status: OrderStatus.pending,
      createdAt: now,
      history: [OrderEvent(OrderStatus.pending, now)],
      deliveryAddress: 'বাজারের পাশে',
      deliveryFee: Pricing.nearDelivery,
      note: 'এটি শেখার জন্য নমুনা অর্ডার।',
      stockTaken: p != null,
    ));
    state = AsyncData([saved, ..._current]);
    if (saved.stockTaken) await _moveStock(saved, -1);
  }

  /// [direction] is -1 when goods are ordered and 1 when they come back.
  Future<void> _moveStock(Order order, int direction) =>
      ref.read(productsControllerProvider.notifier).changeStock({
        for (final i in order.items) i.productId: direction * i.quantity,
      });

  Order _replace(Order order) {
    state = AsyncData([
      for (final o in _current) o.id == order.id ? order : o,
    ]);
    return order;
  }

  /// The buyer's opinion of a finished order.
  Future<void> rate(String orderId, int stars, String review) async =>
      _replace(await _repo.rate(orderId, stars, review));

  /// [notify] is off when something else already told the user.
  Future<void> updateStatus(String orderId, OrderStatus status,
      {bool notify = true, String? courierSlip, String? cancelReason}) async {
    final cancelled = status == OrderStatus.cancelled;
    final before = _current.where((o) => o.id == orderId).firstOrNull?.status;
    final updated = _replace(await _repo.updateStatus(orderId, status,
        courierSlip: courierSlip,
        cancelReason: cancelReason,
        cancelledBy: cancelled ? AppConstants.currentUserId : null));
    // "Out of stock" means there is nothing to put back.
    if (cancelled &&
        before != OrderStatus.cancelled &&
        updated.stockTaken &&
        cancelReason != outOfStockReason) {
      await _moveStock(updated, 1);
    }
    await ref.read(jobsControllerProvider.notifier).orderChanged(updated);
    if (!notify) return;
    final why = cancelled && updated.cancelReason.isNotEmpty
        ? ' কারণ: ${updated.cancelReason}'
        : '';
    final isMine = updated.buyerId == AppConstants.currentUserId;
    await ref.read(notificationsControllerProvider.notifier).push(
          title: 'অর্ডারের অবস্থা: ${status.label}',
          body: isMine
              ? 'আপনার অর্ডার ${Bn.digits(updated.code)} এখন "${status.label}"।$why'
              : 'অর্ডার ${Bn.digits(updated.code)} "${status.label}" করা হয়েছে।$why',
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
