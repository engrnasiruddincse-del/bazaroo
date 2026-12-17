import 'package:bazaroo/core/constants/app_constants.dart';
import 'package:bazaroo/core/errors/app_failure.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/mock_data/mock_services.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/models/product.dart';
import 'package:bazaroo/data/models/service.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/features/orders/screens/order_details_screen.dart';
import 'package:bazaroo/features/products/product_filter.dart';
import 'package:bazaroo/features/products/products_controller.dart';
import 'package:bazaroo/features/search/shop_search.dart';
import 'package:bazaroo/features/sell/spoken_product.dart';
import 'package:bazaroo/features/services/screens/add_business_screen.dart';
import 'package:bazaroo/features/services/screens/business_screen.dart';
import 'package:bazaroo/features/services/services_controller.dart';
import 'package:bazaroo/features/work/jobs_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user =
    '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

const _mine = Business(
  id: 'my1',
  ownerId: AppConstants.currentUserId,
  name: 'আমার পিঠাঘর',
  categoryId: 'homecake',
  kind: BusinessKind.shop,
  phone: '01700000000',
  area: 'মিরপুর',
  district: 'ঢাকা',
  rating: 4.5,
  reviewCount: 3,
  offerings: [Offering(id: 'o1', name: 'ভাপা পিঠা', price: 20, unit: 'পিস')],
);

Future<ProviderContainer> _open() async {
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider
        .overrideWithValue(await SharedPreferences.getInstance()),
  ]);
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
  final c = await _open();
  await c.read(productsControllerProvider.future);
  await c.read(ordersControllerProvider.future);
  await c.read(jobsControllerProvider.future);
  await c.read(businessesControllerProvider.future);
  await c.read(bookingsControllerProvider.future);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AppImage.networkEnabled = false);

  group('stock', () {
    Product product(ProviderContainer c, String id) =>
        c.read(productByIdProvider(id))!;
    Future<Order> buy(ProviderContainer c, String id, double quantity) =>
        c.read(ordersControllerProvider.notifier).placeOrder(
            lines: [(product: product(c, id), quantity: quantity)],
            address: '',
            note: '',
            deliveryFee: 0);

    test('goes down with an order, back up with a cancel, and is kept',
        () async {
      final c = await _container();
      final had = product(c, 'p12').quantity;
      final order = await buy(c, 'p12', 2);
      expect(product(c, 'p12').quantity, had - 2);

      final again = await _open();
      await again.read(productsControllerProvider.future);
      expect(product(again, 'p12').quantity, had - 2);

      final orders = c.read(ordersControllerProvider.notifier);
      await orders.updateStatus(order.id, OrderStatus.cancelled,
          cancelReason: 'ভুল করে অর্ডার দিয়েছি');
      expect(product(c, 'p12').quantity, had);
      final saved = Order.fromJson(c.read(orderByIdProvider(order.id))!.toJson());
      expect(saved.cancelReason, 'ভুল করে অর্ডার দিয়েছি');
      expect(saved.cancelledBy, AppConstants.currentUserId);
      await orders.updateStatus(order.id, OrderStatus.cancelled);
      expect(product(c, 'p12').quantity, had, reason: 'given back only once');
    });

    test('the last one sells out; more than is left is refused', () async {
      final c = await _container();
      final stale = product(c, 'p12');
      final order = await buy(c, 'p12', stale.quantity);
      expect(product(c, 'p12').status, ProductStatus.soldOut);
      await expectLater(
          c.read(ordersControllerProvider.notifier).placeOrder(
              lines: [(product: stale, quantity: 1)],
              address: '', note: '', deliveryFee: 0),
          throwsA(isA<AppFailure>()));
      await c
          .read(ordersControllerProvider.notifier)
          .updateStatus(order.id, OrderStatus.cancelled, cancelReason: 'x');
      expect(product(c, 'p12').status, ProductStatus.active);
      await expectLater(
          buy(c, 'p12', stale.quantity + 1), throwsA(isA<AppFailure>()));
    });

    test('older orders and "out of stock" give nothing back', () async {
      final c = await _container();
      final orders = c.read(ordersControllerProvider.notifier);
      final had = product(c, 'p5').quantity;
      await orders.updateStatus('o2001', OrderStatus.cancelled,
          cancelReason: 'x');
      expect(product(c, 'p5').quantity, had);

      await orders.addSampleSale();
      final sale = c.read(salesProvider).requireValue.first;
      final left = product(c, sale.productId).quantity;
      await orders.updateStatus(sale.id, OrderStatus.cancelled,
          cancelReason: outOfStockReason);
      expect(product(c, sale.productId).quantity, left);
    });
  });

  group('search finds shops', () {
    List<ShopHit> find(String q, [ProductFilter f = const ProductFilter()]) =>
        searchShops(mockBusinesses, mockServiceCategories, q, filter: f);

    test('by what they sell and by the work they do', () {
      expect(find('আলু').first.item!.price, 30);
      for (final (q, id) in [
        ('ধান কাটার লোক লাগবে', 'b21'),
        ('গম কাটা', 'b21'),
        ('মাটি কাটার লোক', 'b22'),
        ('দিনমজুর', 'b23'),
        ('রসমালাই', 'b24'),
        ('কেক', 'b24'),
        ('নকশি কাঁথা', 'b25'),
        ('নকশিকাঁথা', 'b25'),
      ]) {
        expect(find(q).map((h) => h.business.id), contains(id), reason: q);
      }
      expect(find('মহাকাশযান'), isEmpty);
      expect(find(''), isEmpty);
    });

    test('within the chosen filters, and never a closed one', () {
      expect(find('আলু', const ProductFilter(maxPrice: 20)), isEmpty);
      expect(find('আলু', const ProductFilter(district: 'বগুড়া')), isEmpty);
      expect(find('আলু', const ProductFilter(categoryId: 'veg')), isEmpty);
      expect(
          searchShops([_mine.withOpen(false)], mockServiceCategories, 'পিঠা'),
          isEmpty);
    });
  });

  test('home-made food is put in the right category', () {
    for (final n in ['চকলেট কেক', 'ভাপা পিঠা', 'রসমালাই', 'নারকেলের নাড়ু']) {
      expect(guessCategory(n), 'homefood', reason: n);
    }
    expect(guessCategory('নকশি কাঁথা'), 'handicraft');
  });

  test('a shop can be closed, and deleted once its work is done', () async {
    final c = await _container();
    final shops = c.read(businessesControllerProvider.notifier);
    await shops.add(_mine);
    bool listed() => c
        .read(sortedBusinessesProvider)
        .requireValue
        .any((b) => b.id == 'my1');
    expect(listed(), isTrue);
    await shops.save(_mine.withOpen(false));
    expect(listed(), isFalse);
    expect(c.read(myBusinessesProvider), hasLength(1));

    final bookings = await c.read(bookingsControllerProvider.future);
    await expectLater(shops.delete('my1'), throwsA(isA<AppFailure>()));
    await c.read(bookingsControllerProvider.notifier).setStatus(
        bookings.firstWhere((b) => b.businessId == 'my1'),
        BookingStatus.cancelled,
        cancelReason: 'পণ্য শেষ হয়ে গেছে');
    expect(
        c.read(bookingsControllerProvider).requireValue
            .firstWhere((b) => b.businessId == 'my1').cancelReason,
        'পণ্য শেষ হয়ে গেছে');
    await shops.delete('my1');
    expect(c.read(myBusinessesProvider), isEmpty);
    expect((await c.read(serviceRepositoryProvider).fetchBusinesses())
        .any((b) => b.id == 'my1'), isFalse);
  });

  testWidgets('changing a price keeps everything else', (tester) async {
    SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
    final c = await _open();
    await tester.binding.setSurfaceSize(const Size(412, 1800));
    final router = GoRouter(initialLocation: '/', routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(
          path: '/edit',
          builder: (_, _) => const EditBusinessScreen(businessId: 'my1')),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: c, child: MaterialApp.router(routerConfig: router)));
    c.read(businessesControllerProvider);
    await tester.pump(const Duration(seconds: 1));
    c.read(businessesControllerProvider.notifier).add(_mine).ignore();
    await tester.pump(const Duration(seconds: 1));
    router.push('/edit');
    await tester.pumpAndSettle();

    expect(find.text('আমার পিঠাঘর'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, '২০'), '35');
    expect(find.text('৩৫'), findsOneWidget, reason: 'typed digits turn Bangla');
    await tester.ensureVisible(find.text('রেখে দিন'));
    await tester.tap(find.text('রেখে দিন'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    final b = c.read(myBusinessesProvider).single;
    expect(b.offerings.single.price, 35);
    expect(b.offerings.single.id, 'o1');
    expect((b.area, b.rating, b.reviewCount, b.phone),
        ('মিরপুর', 4.5, 3, '01700000000'));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the seller says why an order is cancelled', (tester) async {
    SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
    final c = await _open();
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    await tester.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: OrderDetailsScreen(orderId: 'o2001'))));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('অর্ডার বাতিল করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(outOfStockReason));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.textContaining('বিক্রেতা বাতিল করেছেন। কারণ: $outOfStockReason'),
        findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  group('hiring and ordering ahead', () {
    Future<(ProviderContainer, GoRouter)> page(
        WidgetTester tester, String id) async {
      SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
      final c = await _open();
      await tester.binding.setSurfaceSize(const Size(412, 1600));
      final router = GoRouter(initialLocation: '/b', routes: [
        GoRoute(path: '/b', builder: (_, _) => BusinessScreen(businessId: id)),
        GoRoute(
            path: '/bookings',
            builder: (_, _) => const Scaffold(body: Text('OK'))),
      ]);
      await tester.pumpWidget(UncontrolledProviderScope(
          container: c, child: MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      return (c, router);
    }

    testWidgets('workers are paid per head and per day', (tester) async {
      final (c, _) = await page(tester, 'b21');
      await tester.tap(find.text('যোগ করুন').first); // ৳800 a day
      await tester.pump();
      for (var i = 0; i < 14; i++) {
        await tester.tap(find.byTooltip('বাড়ান').first);
        await tester.pump();
      }
      // The team has twelve people.
      await tester.tap(find.text('বুকিং করুন • ৳৯,৬০০'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('দিন বাড়ান'));
      await tester.pump();
      expect(find.text('৳১৯,২০০'), findsWidgets);
      expect(find.text('কোন সময়ে?'), findsNothing);
      expect(find.text('কাজের লোকের খাবার আপনাকে দিতে হবে।'), findsOneWidget);
      await tester.ensureVisible(find.text('অনুরোধ পাঠান'));
      await tester.tap(find.text('অনুরোধ পাঠান'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final b = Booking.fromJson(
          c.read(bookingsControllerProvider).requireValue.first.toJson());
      expect((b.total, b.lines.single.amount, b.needsMeals),
          (19200, '১২ জন × ২ দিন', true));
      expect(b.scheduledAt!.hour, 7);
    });

    testWidgets('a cake is ordered for a day the maker can manage',
        (tester) async {
      final (c, _) = await page(tester, 'b24');
      await tester.tap(find.text('যোগ করুন').first);
      await tester.pump();
      await tester.tap(find.textContaining('অর্ডার করুন •'));
      await tester.pumpAndSettle();
      expect(find.text('আজ'), findsNothing);
      expect(find.text('আগামীকাল'), findsOneWidget);
      await tester.ensureVisible(find.text('অর্ডার পাঠান'));
      await tester.tap(find.text('অর্ডার পাঠান'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final b = c.read(bookingsControllerProvider).requireValue.first;
      expect(b.scheduledAt!.isAfter(DateTime.now()), isTrue);
      expect(b.lines.single.days, 1);
    });

    testWidgets('a new team leader taps the work and adds a price',
        (tester) async {
      SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
      final c = await _open();
      await tester.binding.setSurfaceSize(const Size(412, 2200));
      await tester.pumpWidget(UncontrolledProviderScope(
          container: c,
          child: const MaterialApp(
              home: AddBusinessScreen(categoryId: 'harvest'))));
      await tester.pumpAndSettle();
      const work = 'গম কাটা, একজন সারাদিন';
      await tester.tap(find.widgetWithText(ActionChip, work));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ActionChip, work), findsNothing);
      expect(find.widgetWithText(TextFormField, work), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'জন'), findsOneWidget);
      expect(find.text('খাবার গ্রাহক দেবেন'), findsOneWidget);
    });
  });
}
