import 'dart:io';

import 'package:bazaroo/core/constants/app_constants.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/data/mock_data/mock_categories.dart';
import 'package:bazaroo/data/mock_data/mock_products.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/cart/cart_controller.dart';
import 'package:bazaroo/features/chat/chat_controller.dart';
import 'package:bazaroo/features/home/home_providers.dart';
import 'package:bazaroo/features/notifications/notifications_controller.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/features/products/product_filter.dart';
import 'package:bazaroo/features/products/products_controller.dart';
import 'package:bazaroo/features/products/reviews.dart';
import 'package:bazaroo/features/work/jobs_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user =
    '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

Future<ProviderContainer> _container([Map<String, Object>? prefs]) async {
  SharedPreferences.setMockInitialValues(
      prefs ?? {LocalStorage.kUserProfile: _user});
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
  addTearDown(c.dispose);
  await c.read(productsControllerProvider.future);
  await c.read(ordersControllerProvider.future);
  await c.read(jobsControllerProvider.future);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the version shown in the app matches pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: ${AppConstants.appVersion}+'));
  });

  test('a search puts products with that name first', () {
    final r = applyProductFilter(
        mockProducts, const ProductFilter(query: 'আম'), null, mockCategories);
    final named = r.map((p) => p.name.contains('আম')).toList();
    expect(named.first, isTrue);
    expect(named.lastIndexOf(true), lessThan(named.indexOf(false)));
  });

  test('home never offers the user their own products', () async {
    final c = await _container();
    expect(c.read(myProductsProvider), isNotEmpty);
    for (final provider in [
      popularProductsProvider, //
      recommendedProductsProvider, nationwideProductsProvider,
    ]) {
      expect(
          c.read(provider).requireValue.any(
              (p) => p.sellerId == AppConstants.currentUserId),
          isFalse);
    }
  });

  test('categories without products come last', () async {
    final c = await _container();
    await c.read(categoriesProvider.future);
    final list = c.read(shopCategoriesProvider).requireValue;
    expect(list, hasLength(mockCategories.length));
    expect(list.first.id, isNot('agri'));
  });

  test('every order status has its own name', () {
    final labels = OrderStatus.values.map((s) => s.label).toSet();
    expect(labels, hasLength(OrderStatus.values.length));
    expect(OrderStatus.confirmed.next, OrderStatus.readyForPickup);
    expect(OrderStatus.readyForPickup.next, OrderStatus.delivered);
  });

  test('the notification switch hides the unread count', () async {
    final c = await _container();
    await c.read(notificationsControllerProvider.future);
    expect(c.read(unreadNotificationCountProvider), greaterThan(0));
    await c.read(notificationsEnabledProvider.notifier).set(false);
    expect(c.read(unreadNotificationCountProvider), 0);
  });

  test('cart groups by seller, skips own goods and survives a restart',
      () async {
    final c = await _container();
    final bySeller = <String, List<String>>{};
    for (final p in mockProducts.where(canOrder)) {
      bySeller.putIfAbsent(p.sellerId, () => []).add(p.id);
    }
    final pair = bySeller.values.firstWhere((ids) => ids.length > 1);
    final other = bySeller.values.firstWhere((ids) => ids != pair).first;
    final cart = c.read(cartControllerProvider.notifier);
    for (final id in [pair[0], pair[1], other]) {
      cart.add(c.read(productByIdProvider(id))!);
    }
    cart.add(c.read(myProductsProvider).first);
    final first = c.read(productByIdProvider(pair[0]))!;
    cart.add(first, first.quantity * 2);
    expect(c.read(cartCountProvider), 3);
    final group = c.read(cartBySellerProvider)[first.sellerId]!;
    expect(group, hasLength(2));
    expect(group.first.quantity, first.quantity);

    final again = ProviderContainer(overrides: [
      sharedPreferencesProvider
          .overrideWithValue(await SharedPreferences.getInstance()),
    ]);
    addTearDown(again.dispose);
    expect(again.read(cartControllerProvider), hasLength(4));
  });

  test('one order carries several products and can be rated', () async {
    final c = await _container();
    final p = c.read(productByIdProvider('p12'))!;
    final q = c.read(productByIdProvider('p7'))!;
    final orders = c.read(ordersControllerProvider.notifier);
    final order = await orders.placeOrder(
        lines: [(product: p, quantity: 2), (product: q, quantity: 3)],
        address: 'মিরপুর', note: '', deliveryFee: 80);
    expect(order.subtotal, 2 * p.price + 3 * q.price);
    expect(order.total, order.subtotal + 80);

    final copy = Order.fromJson(order.toJson());
    expect(copy.items.map((i) => i.productId), ['p12', 'p7']);
    expect(copy.total, order.total);

    await orders.rate(order.id, 4, 'ভালো');
    expect(c.read(orderByIdProvider(order.id))!.rating, 4);
    c.listen(sellerReviewsProvider(p.sellerId), (_, _) {});
    await Future<void>.delayed(const Duration(seconds: 1));
    final reviews = c.read(sellerReviewsProvider(p.sellerId)).requireValue;
    expect(reviews.first.comment, 'ভালো');
  });

  test('an order is on the way once the rider leaves with it', () async {
    final c = await _container();
    final orders = c.read(ordersControllerProvider.notifier);
    final sale = c.read(salesProvider).requireValue.firstWhere(
        (o) => o.homeDelivery && o.status == OrderStatus.pending);
    await orders.updateStatus(sale.id, OrderStatus.readyForPickup);
    final jobs = c.read(jobsControllerProvider.notifier);
    OrderStatus status() => c.read(orderByIdProvider(sale.id))!.status;
    for (final expected in [
      OrderStatus.readyForPickup, OrderStatus.shipped, OrderStatus.delivered, //
    ]) {
      await jobs.demoStep(c.read(orderJobProvider(sale.id))!);
      expect(status(), expected);
    }
  });

  test('blocked people no longer reach the chat', () async {
    final c = await _container();
    await c.read(chatControllerProvider.future);
    final conv = c.read(chatControllerProvider).requireValue.first;
    await c
        .read(blockedPeopleProvider.notifier)
        .set(conv.otherUserId, blocked: true);
    await c.read(chatControllerProvider.notifier).send(conv.id, 'হ্যালো');
    await Future<void>.delayed(const Duration(seconds: 4));
    final messages = c
        .read(chatControllerProvider)
        .requireValue
        .firstWhere((x) => x.id == conv.id)
        .messages;
    expect(messages.last.senderId, AppConstants.currentUserId);
  });
}
