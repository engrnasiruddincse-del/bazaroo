import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage.dart';
import '../../data/models/product.dart';
import '../../data/repositories/repository_providers.dart';
import '../products/products_controller.dart';

/// A product and how much of it.
typedef CartLine = ({Product product, double quantity});

/// Product id → quantity, in the order things were added. Kept on the phone.
class CartController extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() {
    final raw = ref.watch(localStorageProvider).getJson(LocalStorage.kCart);
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (e.value case final num q) '${e.key}': q.toDouble(),
    };
  }

  /// Adds to what is already there, never past the stock.
  void add(Product p, [double quantity = 1]) =>
      setQuantity(p, (state[p.id] ?? 0) + quantity);

  void setQuantity(Product p, double quantity) => _save({
    ...state,
    p.id: quantity.clamp(1, p.quantity < 1 ? 1 : p.quantity),
  });

  void remove(Iterable<String> productIds) =>
      _save({...state}..removeWhere((id, _) => productIds.contains(id)));

  void _save(Map<String, double> next) {
    state = next;
    ref.read(localStorageProvider).setJson(LocalStorage.kCart, next);
  }
}

final cartControllerProvider =
    NotifierProvider<CartController, Map<String, double>>(CartController.new);

bool canOrder(Product p) =>
    p.isActive && p.quantity > 0 && p.sellerId != AppConstants.currentUserId;

/// Cart lines that can still be ordered, grouped by seller: each seller
/// delivers once, so each group becomes one order.
final cartBySellerProvider = Provider<Map<String, List<CartLine>>>((ref) {
  final groups = <String, List<CartLine>>{};
  for (final MapEntry(:key, :value)
      in ref.watch(cartControllerProvider).entries) {
    final p = ref.watch(productByIdProvider(key));
    if (p == null || !canOrder(p)) continue;
    groups.putIfAbsent(p.sellerId, () => []).add((
      product: p,
      quantity: value > p.quantity ? p.quantity : value,
    ));
  }
  return groups;
});

final cartCountProvider = Provider<int>(
  (ref) => ref
      .watch(cartBySellerProvider)
      .values
      .fold(0, (sum, lines) => sum + lines.length),
);
