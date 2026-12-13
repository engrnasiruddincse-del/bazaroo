import 'package:bazaroo/core/constants/app_constants.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/data/mock_data/mock_categories.dart';
import 'package:bazaroo/data/mock_data/mock_products.dart';
import 'package:bazaroo/data/models/location_info.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/models/product.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/location/location_controller.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/features/products/product_filter.dart';
import 'package:bazaroo/features/products/products_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A GPS fix in Mirpur, Dhaka (test fixture, not a real user).
const mirpur = LocationInfo(
  source: LocationSource.gps,
  latitude: 23.8060,
  longitude: 90.3680,
  area: 'মিরপুর',
  district: 'ঢাকা',
);

Future<ProviderContainer> makeContainer([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('product filter', () {
    test('Bangla search matches name, category and district', () {
      final r = applyProductFilter(mockProducts,
          const ProductFilter(query: 'ইলিশ'), null, mockCategories);
      expect(r.map((p) => p.id), contains('p12'));

      final byDistrict = applyProductFilter(mockProducts,
          const ProductFilter(query: 'রাজশাহী'), null, mockCategories);
      expect(byDistrict, isNotEmpty);
      expect(
          byDistrict.every((p) => [
                p.name, p.description, p.sellerName, p.division,
                p.district, p.upazila, p.area,
              ].join(' ').contains('রাজশাহী')),
          isTrue);
    });

    test('price sort and range', () {
      final r = applyProductFilter(
        mockProducts,
        const ProductFilter(minPrice: 100, maxPrice: 1000, sort: SortOption.priceLow),
        null,
        mockCategories,
      );
      expect(r.first.price, greaterThanOrEqualTo(100));
      expect(r.last.price, lessThanOrEqualTo(1000));
      for (var i = 1; i < r.length; i++) {
        expect(r[i].price, greaterThanOrEqualTo(r[i - 1].price));
      }
    });

    test('distance filter keeps only products within radius, nearest first', () {
      final r = applyProductFilter(
        mockProducts,
        const ProductFilter(maxDistanceKm: 20, sort: SortOption.nearest),
        mirpur,
        mockCategories,
      );
      expect(r, isNotEmpty);
      final d = r.map((p) => distanceToProduct(mirpur, p)!).toList();
      expect(d.every((km) => km <= 20), isTrue);
      for (var i = 1; i < d.length; i++) {
        expect(d[i], greaterThanOrEqualTo(d[i - 1]));
      }
    });

    test('paused products are hidden', () {
      final paused = [mockProducts.first.copyWith(status: ProductStatus.paused)];
      expect(applyProductFilter(paused, const ProductFilter(), null, mockCategories),
          isEmpty);
    });
  });

  group('nearby products provider', () {
    test('empty without a location', () async {
      final c = await makeContainer();
      await c.read(productsControllerProvider.future);
      expect(c.read(nearbyProductsProvider).asData?.value, isEmpty);
    });

    test('uses saved GPS location and distance filter', () async {
      final c = await makeContainer({
        LocalStorage.kSelectedLocation:
            '{"source":"gps","latitude":23.806,"longitude":90.368,"district":"ঢাকা"}',
      });
      await c.read(productsControllerProvider.future);
      await c.read(distanceFilterProvider.notifier).set(5);
      final within5 = c.read(nearbyProductsProvider).asData!.value;
      expect(within5, isNotEmpty);

      await c.read(distanceFilterProvider.notifier).set(null);
      final all = c.read(nearbyProductsProvider).asData!.value;
      expect(all.length, greaterThan(within5.length));
    });
  });

  group('local publishing & orders', () {
    test('published product appears in catalogue and persists', () async {
      final c = await makeContainer();
      await c.read(productsControllerProvider.future);
      final p = Product(
        id: 'ptest',
        name: 'পরীক্ষার লাউ',
        description: '',
        price: 50,
        unit: 'পিস',
        categoryId: 'veg',
        images: const [],
        sellerId: AppConstants.currentUserId,
        sellerName: 'টেস্ট',
        quantity: 10,
        latitude: 23.80,
        longitude: 90.36,
        division: 'ঢাকা',
        district: 'ঢাকা',
        upazila: 'মিরপুর',
        area: '',
        createdAt: DateTime.now(),
      );
      await c.read(productsControllerProvider.notifier).publish(p);
      expect(c.read(myProductsProvider).map((e) => e.id), contains('ptest'));

      // New container on same prefs → loaded from storage.
      final sp = await SharedPreferences.getInstance();
      final c2 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
      addTearDown(c2.dispose);
      final list = await c2.read(productsControllerProvider.future);
      expect(list.map((e) => e.id), contains('ptest'));
    });

    test('seller can advance an order and buyer sees the timeline', () async {
      final c = await makeContainer();
      await c.read(ordersControllerProvider.future);
      final pendingSale = c
          .read(salesProvider)
          .asData!
          .value
          .firstWhere((o) => o.status == OrderStatus.pending);
      await c
          .read(ordersControllerProvider.notifier)
          .updateStatus(pendingSale.id, OrderStatus.confirmed);
      final updated = c.read(orderByIdProvider(pendingSale.id))!;
      expect(updated.status, OrderStatus.confirmed);
      expect(updated.history.last.status, OrderStatus.confirmed);
    });
  });
}
