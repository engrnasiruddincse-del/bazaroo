import '../../core/utils/banglish.dart';
import '../../core/utils/bn_format.dart';
import '../../data/models/location_info.dart';
import '../../data/models/service.dart';
import '../products/product_filter.dart';
import '../services/services_controller.dart';

/// A shop or service that fits a search, with the [item] on its price list
/// that was asked for, if it was one.
typedef ShopHit = ({Business business, Offering? item});

Set<String> _words(String s) => Bn.normalize(s.toLowerCase())
    .split(RegExp(r'[\s(),\-–/।]+'))
    .where((w) => w.isNotEmpty)
    .toSet();

/// Said around what is wanted, without naming it: "ধান কাটার লোক লাগবে".
final _around = _words('লোক লাগবে দরকার চাই খুঁজছি আছে একজন জন ও');

Set<String> _wanted(String query) {
  final all = _words(toBanglaQuery(query));
  final left = all.difference(_around);
  return left.isEmpty ? all : left;
}

/// "কাটার" also finds "কাটা", and "মির" finds "মিরপুর".
bool _has(Set<String> words, String w) => words.any(
    (x) => x.startsWith(w) || x.length >= 3 && w.startsWith(x));

bool matchesServiceCategory(ServiceCategory c, String query) {
  final words = _words('${c.name} ${c.group}');
  return _wanted(query).every((w) => _has(words, w));
}

/// Open shops and services for [query]; those selling the thing itself come
/// first. Keeps the order of [businesses], which is nearest first.
List<ShopHit> searchShops(
  List<Business> businesses,
  List<ServiceCategory> categories,
  String query, {
  ProductFilter filter = const ProductFilter(),
  LocationInfo? from,
}) {
  final wanted = _wanted(query);
  // A chosen product category leaves no room for shops.
  if (wanted.isEmpty || filter.categoryId != null) return const [];
  final priced = filter.minPrice != null || filter.maxPrice != null;
  final items = <ShopHit>[];
  final shops = <ShopHit>[];
  for (final b in businesses) {
    if (!b.isOpen) continue;
    if (filter.district != null && b.district != filter.district) continue;
    if (filter.maxDistanceKm != null) {
      final km = distanceToBusiness(from, b);
      if (km == null || km > filter.maxDistanceKm!) continue;
    }
    final category =
        categories.where((c) => c.id == b.categoryId).firstOrNull?.name ?? '';
    final about = _words('${b.name} $category ${b.locationLabel}');
    var found = false;
    for (final o in b.offerings) {
      final name = _words(o.name);
      if (!wanted.any((w) => _has(name, w)) ||
          !wanted.every((w) => _has(name, w) || _has(about, w)) ||
          o.price < (filter.minPrice ?? 0) ||
          o.price > (filter.maxPrice ?? double.infinity)) {
        continue;
      }
      items.add((business: b, item: o));
      found = true;
    }
    if (!found && !priced && wanted.every((w) => _has(about, w))) {
      shops.add((business: b, item: null));
    }
  }
  if (filter.sort == SortOption.priceLow) {
    items.sort((a, b) => a.item!.price.compareTo(b.item!.price));
  } else if (filter.sort == SortOption.priceHigh) {
    items.sort((a, b) => b.item!.price.compareTo(a.item!.price));
  }
  return [...items, ...shops];
}
