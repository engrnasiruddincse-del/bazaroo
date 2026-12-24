import '../../core/utils/banglish.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/category.dart';
import '../../data/models/location_info.dart';
import '../../data/models/product.dart';
import '../location/location_controller.dart';

enum SortOption { newest, priceLow, priceHigh, nearest, popular }

extension SortOptionX on SortOption {
  String get label => switch (this) {
        SortOption.newest => 'নতুন আগে',
        SortOption.priceLow => 'কম দাম',
        SortOption.priceHigh => 'বেশি দাম',
        SortOption.nearest => 'কাছের পণ্য',
        SortOption.popular => 'জনপ্রিয়',
      };
}

/// Immutable product query used by search, listings and filters.
class ProductFilter {
  const ProductFilter({
    this.query = '',
    this.categoryId,
    this.district,
    this.minPrice,
    this.maxPrice,
    this.maxDistanceKm,
    this.sellerId,
    this.sort = SortOption.newest,
  });

  final String query;
  final String? categoryId;
  final String? district;
  final double? minPrice;
  final double? maxPrice;
  final double? maxDistanceKm;
  final String? sellerId;
  final SortOption sort;

  /// Number of active refinements (for the filter badge).
  int get activeCount => [
        categoryId,
        district,
        minPrice,
        maxPrice,
        maxDistanceKm,
      ].where((e) => e != null).length;

  ProductFilter copyWith({
    String? query,
    String? Function()? categoryId,
    String? Function()? district,
    double? Function()? minPrice,
    double? Function()? maxPrice,
    double? Function()? maxDistanceKm,
    SortOption? sort,
  }) =>
      ProductFilter(
        query: query ?? this.query,
        categoryId: categoryId != null ? categoryId() : this.categoryId,
        district: district != null ? district() : this.district,
        minPrice: minPrice != null ? minPrice() : this.minPrice,
        maxPrice: maxPrice != null ? maxPrice() : this.maxPrice,
        maxDistanceKm:
            maxDistanceKm != null ? maxDistanceKm() : this.maxDistanceKm,
        sellerId: sellerId,
        sort: sort ?? this.sort,
      );

  ProductFilter clearRefinements() =>
      ProductFilter(query: query, sort: sort, sellerId: sellerId);
}

String _norm(String s) => Bn.normalize(s.toLowerCase()).trim();

bool matchesQuery(Product p, String query, List<Category> categories) {
  final q = _norm(toBanglaQuery(query));
  if (q.isEmpty) return true;
  final category = categories
      .where((c) => c.id == p.categoryId)
      .map((c) => c.name)
      .join();
  final haystack = _norm([
    p.name,
    p.description,
    p.subcategory ?? '',
    category,
    p.sellerName,
    p.district,
    p.upazila,
    p.area,
    p.division,
  ].join(' '));
  return q.split(RegExp(r'\s+')).every(haystack.contains);
}

/// How well [p] fits [query]: 0 the name has every word, 1 its kind does,
/// 2 only the description, seller or place does.
int matchRank(Product p, String query, List<Category> categories) {
  final words = _norm(toBanglaQuery(query)).split(RegExp(r'\s+'));
  final name = _norm(p.name);
  if (words.every(name.contains)) return 0;
  final category =
      categories.where((c) => c.id == p.categoryId).map((c) => c.name).join();
  final kind = _norm('$name ${p.subcategory ?? ''} $category');
  return words.every(kind.contains) ? 1 : 2;
}

/// Filters and sorts [products]. Only active products are returned.
List<Product> applyProductFilter(
  List<Product> products,
  ProductFilter f,
  LocationInfo? location,
  List<Category> categories,
) {
  final result = products.where((p) {
    if (!p.isActive) return false;
    if (f.sellerId != null && p.sellerId != f.sellerId) return false;
    if (f.categoryId != null && p.categoryId != f.categoryId) return false;
    if (f.district != null && p.district != f.district) return false;
    if (f.minPrice != null && p.price < f.minPrice!) return false;
    if (f.maxPrice != null && p.price > f.maxPrice!) return false;
    if (f.maxDistanceKm != null) {
      final d = distanceToProduct(location, p);
      if (d == null || d > f.maxDistanceKm!) return false;
    }
    return matchesQuery(p, f.query, categories);
  }).toList();

  int byDistance(Product a, Product b) {
    final da = distanceToProduct(location, a) ?? double.infinity;
    final db = distanceToProduct(location, b) ?? double.infinity;
    return da.compareTo(db);
  }

  switch (f.sort) {
    case SortOption.newest:
      result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case SortOption.priceLow:
      result.sort((a, b) => a.price.compareTo(b.price));
    case SortOption.priceHigh:
      result.sort((a, b) => b.price.compareTo(a.price));
    case SortOption.nearest:
      result.sort(byDistance);
    case SortOption.popular:
      result.sort((a, b) => b.popularity.compareTo(a.popularity));
  }
  if (f.query.trim().isEmpty) return result;
  // Best matches first, each group keeping the chosen order.
  final ranked = <List<Product>>[[], [], []];
  for (final p in result) {
    ranked[matchRank(p, f.query, categories)].add(p);
  }
  return [for (final group in ranked) ...group];
}
