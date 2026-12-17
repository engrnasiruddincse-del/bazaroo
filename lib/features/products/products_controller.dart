import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/category.dart';
import '../../data/models/product.dart';
import '../../data/models/seller.dart';
import '../../data/repositories/interfaces/product_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';
import '../location/location_controller.dart';

/// Full catalogue (all statuses). UI should use the derived providers.
class ProductsController extends AsyncNotifier<List<Product>> {
  ProductRepository get _repo => ref.read(productRepositoryProvider);

  @override
  Future<List<Product>> build() async {
    final userName = ref.watch(authControllerProvider.select((u) => u?.name));
    final list = await _repo.fetchProducts();
    if (userName == null) return list;
    // The demo user's products carry the profile name.
    return [
      for (final p in list)
        p.sellerId == AppConstants.currentUserId
            ? p.copyWith(sellerName: userName)
            : p,
    ];
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  List<Product> get _current => state.asData?.value ?? const [];

  Future<Product> publish(Product product) async {
    final saved = await _repo.createProduct(product);
    state = AsyncData([saved, ..._current]);
    return saved;
  }

  Future<void> save(Product product) async {
    final saved = await _repo.updateProduct(product);
    state = AsyncData([
      for (final p in _current) p.id == saved.id ? saved : p,
    ]);
  }

  Future<void> setStatus(String id, ProductStatus status) async {
    final p = _current.firstWhere((e) => e.id == id);
    await save(p.copyWith(status: status));
  }

  Future<void> changeStock(Map<String, double> change) async {
    final changed = {
      for (final p in await _repo.changeStock(change)) p.id: p,
    };
    state = AsyncData([
      for (final p in _current)
        if (changed[p.id] case final c?)
          p.copyWith(quantity: c.quantity, status: c.status)
        else
          p,
    ]);
  }

  Future<void> delete(String id) async {
    await _repo.deleteProduct(id);
    state = AsyncData(_current.where((p) => p.id != id).toList());
  }
}

final productsControllerProvider =
    AsyncNotifierProvider<ProductsController, List<Product>>(
        ProductsController.new);

/// Active (publicly visible) products.
final activeProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  return ref
      .watch(productsControllerProvider)
      .whenData((list) => list.where((p) => p.isActive).toList());
});

/// What the user can buy: active products of other sellers.
final buyableProductsProvider = Provider<AsyncValue<List<Product>>>((ref) =>
    ref.watch(activeProductsProvider).whenData((list) => list
        .where((p) => p.sellerId != AppConstants.currentUserId)
        .toList()));

final productByIdProvider = Provider.family<Product?, String>((ref, id) {
  final list = ref.watch(productsControllerProvider).asData?.value;
  if (list == null) return null;
  for (final p in list) {
    if (p.id == id) return p;
  }
  return null;
});

final myProductsProvider = Provider<List<Product>>((ref) {
  final list = ref.watch(productsControllerProvider).asData?.value ?? [];
  return list.where((p) => p.sellerId == AppConstants.currentUserId).toList();
});

/// Nearby products, nearest first, within the selected distance filter.
/// Empty when there are no coordinates for the user.
final nearbyProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final location = ref.watch(locationControllerProvider).location;
  final radius = ref.watch(distanceFilterProvider);
  return ref.watch(buyableProductsProvider).whenData((list) {
    if (location == null || !location.hasCoordinates) return <Product>[];
    final withDistance = <(Product, double)>[];
    for (final p in list) {
      final d = distanceToProduct(location, p);
      if (d == null) continue;
      if (radius != null && d > radius) continue;
      withDistance.add((p, d));
    }
    withDistance.sort((a, b) => a.$2.compareTo(b.$2));
    return withDistance.map((e) => e.$1).toList();
  });
});

// ---- catalogue reference data -------------------------------------------

final categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).fetchCategories(),
);

/// Categories for shoppers: those with products first.
final shopCategoriesProvider = Provider<AsyncValue<List<Category>>>((ref) {
  final filled = {
    for (final p in ref.watch(activeProductsProvider).asData?.value ??
        const <Product>[])
      p.categoryId,
  };
  return ref.watch(categoriesProvider).whenData((list) => [
        ...list.where((c) => filled.contains(c.id)),
        ...list.where((c) => !filled.contains(c.id)),
      ]);
});

final categoryByIdProvider = Provider.family<Category?, String>((ref, id) {
  final list = ref.watch(categoriesProvider).asData?.value ?? const [];
  for (final c in list) {
    if (c.id == id) return c;
  }
  return null;
});

final sellersProvider = FutureProvider<List<Seller>>(
  (ref) => ref.watch(sellerRepositoryProvider).fetchSellers(),
);

final sellerByIdProvider = Provider.family<Seller?, String>((ref, id) {
  final list = ref.watch(sellersProvider).asData?.value ?? const [];
  for (final s in list) {
    if (s.id == id) return s;
  }
  return null;
});
