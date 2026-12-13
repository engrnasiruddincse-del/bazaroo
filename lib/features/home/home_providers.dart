import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/product.dart';
import '../../data/models/seller.dart';
import '../favorites/favorites_controller.dart';
import '../location/location_controller.dart';
import '../products/products_controller.dart';

final popularProductsProvider = Provider<AsyncValue<List<Product>>>((ref) =>
    ref.watch(activeProductsProvider).whenData(
        (l) => [...l]..sort((a, b) => b.popularity.compareTo(a.popularity))));

final newestProductsProvider = Provider<AsyncValue<List<Product>>>((ref) =>
    ref.watch(activeProductsProvider).whenData(
        (l) => [...l]..sort((a, b) => b.createdAt.compareTo(a.createdAt))));

/// Products from across the country: farthest-first variety when the user's
/// location is known (one per district first), otherwise all by district.
final nationwideProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final loc = ref.watch(locationControllerProvider).location;
  return ref.watch(activeProductsProvider).whenData((l) {
    final sorted = [...l]..sort((a, b) {
        final da = distanceToProduct(loc, a) ?? 0;
        final db = distanceToProduct(loc, b) ?? 0;
        return db.compareTo(da);
      });
    final seen = <String>{};
    final firstPerDistrict = <Product>[];
    final rest = <Product>[];
    for (final p in sorted) {
      (seen.add(p.district) ? firstPerDistrict : rest).add(p);
    }
    return [...firstPerDistrict, ...rest];
  });
});

/// Recommendations from categories the user has favourited; falls back to
/// popular items.
final recommendedProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final favs = ref.watch(favoritesControllerProvider);
  return ref.watch(activeProductsProvider).whenData((l) {
    final favCats =
        l.where((p) => favs.contains(p.id)).map((p) => p.categoryId).toSet();
    int score(Product p) =>
        (favCats.contains(p.categoryId) ? 1000 : 0) +
        (favs.contains(p.id) ? -2000 : 0) +
        p.popularity ~/ 10 +
        (p.id.hashCode % 37);
    return [...l]..sort((a, b) => score(b).compareTo(score(a)));
  });
});

final popularSellersProvider = Provider<AsyncValue<List<Seller>>>((ref) =>
    ref.watch(sellersProvider).whenData((l) => [...l]
      ..sort((a, b) =>
          (b.rating * b.reviewCount).compareTo(a.rating * a.reviewCount))));
