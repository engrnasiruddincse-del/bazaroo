import 'package:bazaroo/data/models/post.dart';
import 'package:bazaroo/data/models/service.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/community/community_controller.dart';
import 'package:bazaroo/features/services/screens/business_screen.dart';
import 'package:bazaroo/features/services/services_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container(SharedPreferences sp) async {
  final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(sp)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUpAll(() => AppImage.networkEnabled = false);

  testWidgets('grocery shop: add items, order, order is saved',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      LocalStorage.kUserProfile:
          '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}',
    });
    final c = await _container(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(412, 1400));
    final router = GoRouter(initialLocation: '/b', routes: [
      GoRoute(
          path: '/b',
          builder: (_, _) => const BusinessScreen(businessId: 'b1')),
      GoRoute(
          path: '/bookings', builder: (_, _) => const Scaffold(body: Text('OK'))),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: c, child: MaterialApp.router(routerConfig: router)));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    await tester.tap(find.text('যোগ করুন').first); // rice ৳75
    await tester.pump();
    await tester.tap(find.byTooltip('বাড়ান').first);
    await tester.pump();
    expect(find.text('অর্ডার করুন • ৳১৫০'), findsOneWidget);

    await tester.tap(find.text('অর্ডার করুন • ৳১৫০'));
    await tester.pumpAndSettle();
    expect(find.text('৳১৮০'), findsOneWidget); // with ৳30 delivery
    await tester.tap(find.text('অর্ডার পাঠান'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('OK'), findsOneWidget);
    final saved = c.read(bookingsControllerProvider).requireValue;
    expect(saved.first.businessId, 'b1');
    expect(saved.first.kind, BusinessKind.shop);
    expect(saved.first.total, 180);
    await tester.pump(const Duration(seconds: 5));
  });

  test('owner can add a parlour and complete the sample request', () async {
    SharedPreferences.setMockInitialValues({});
    final c = await _container(await SharedPreferences.getInstance());
    await c.read(businessesControllerProvider.future);
    await c.read(businessesControllerProvider.notifier).add(const Business(
          id: 'my1',
          ownerId: 'u_me',
          name: 'আমার পার্লার',
          categoryId: 'parlour',
          kind: BusinessKind.service,
          phone: '01700000000',
          area: 'মিরপুর',
          district: 'ঢাকা',
          offerings: [Offering(id: 'o', name: 'ফেসিয়াল', price: 500)],
        ));
    await c.read(bookingsControllerProvider.future);
    expect(c.read(pendingIncomingBookingsProvider), 1);

    final n = c.read(bookingsControllerProvider.notifier);
    Booking current() => c
        .read(bookingsControllerProvider)
        .requireValue
        .firstWhere((b) => b.businessId == 'my1');
    while (current().status.next != null) {
      await n.setStatus(current(), current().status.next!);
    }
    expect(current().status, BookingStatus.done);
    expect(c.read(pendingIncomingBookingsProvider), 0);

    final reloaded = await c.read(serviceRepositoryProvider).fetchBusinesses();
    expect(reloaded.first.name, 'আমার পার্লার');
  });

  test('community: post, like, comment and hide survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final c = await _container(sp);
    await c.read(communityControllerProvider.future);
    final n = c.read(communityControllerProvider.notifier);
    await n.publish(text: '৫ কেজি গুড় লাগবে', type: PostType.need);
    final id = c.read(communityControllerProvider).requireValue.first.id;
    await n.toggleLike(c.read(postByIdProvider(id))!);
    await n.comment(c.read(postByIdProvider(id))!, 'আছে');
    await n.hide('w1');

    final again = await _container(sp);
    final posts = await again.read(communityControllerProvider.future);
    final mine = posts.firstWhere((p) => p.id == id);
    expect(mine.likes, 1);
    expect(mine.comments.single.text, 'আছে');
    expect(posts.any((p) => p.id == 'w1'), isFalse);
    expect(posts.any((p) => p.id == 'w2'), isTrue);
  });
}
