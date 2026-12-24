import 'dart:convert';

import 'package:bazaroo/core/constants/app_constants.dart';
import 'package:bazaroo/core/errors/app_failure.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/mock_data/mock_services.dart';
import 'package:bazaroo/data/models/service.dart';
import 'package:bazaroo/data/models/verification.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/services/screens/add_business_screen.dart';
import 'package:bazaroo/features/services/screens/bookings_screen.dart';
import 'package:bazaroo/features/services/screens/business_screen.dart';
import 'package:bazaroo/features/services/services_controller.dart';
import 'package:bazaroo/features/verify/verification_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user =
    '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
    ],
  );
  addTearDown(c.dispose);
  await c.read(businessesControllerProvider.future);
  await c.read(bookingsControllerProvider.future);
  return c;
}

/// A visit request to the current user's own painting business.
Booking _visit({
  String customer = 'u_other',
  String owner = AppConstants.currentUserId,
}) => Booking(
  id: 'kq',
  businessId: 'my1',
  businessName: 'আমার রং ঘর',
  businessOwnerId: owner,
  kind: BusinessKind.service,
  customerId: customer,
  customerName: 'করিম',
  customerPhone: '01711111111',
  lines: const [],
  address: 'মিরপুর',
  createdAt: DateTime(2026, 12, 1),
  materials: Materials.withMaterials,
  quote: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AppImage.networkEnabled = false);

  test('building work has its own examples and is hired by the day', () {
    ServiceCategory cat(String id) =>
        mockServiceCategories.firstWhere((c) => c.id == id);
    for (final id in ['build', 'mason', 'paint', 'tiles', 'wood']) {
      expect(
        (cat(id).building, cat(id).byDay, cat(id).examples.isNotEmpty),
        (true, true, true),
        reason: id,
      );
    }
    expect(cat('harvest').building, isFalse);
    expect(
      cat('paint').examples.any((e) => e.$2 == Offering.workerUnit),
      isTrue,
    );
  });

  test('a business keeps its work photos and materials', () {
    final b = mockBusinesses.firstWhere((b) => b.id == 'b26');
    final back = Business.fromJson(
      jsonDecode(jsonEncode(b.toJson().cast<String, dynamic>()))
          as Map<String, dynamic>,
    );
    expect((back.materials, back.quoteVisit), (Materials.either, true));
    final withPhotos = Business.fromJson({
      ...b.toJson(),
      'photos': ['/a.jpg'],
    });
    expect(withPhotos.photos, ['/a.jpg']);
    // Saved before this version: nothing said.
    final old = Business.fromJson(
      {...b.toJson()}
        ..remove('materials')
        ..remove('photos'),
    );
    expect(old.materials, Materials.unsaid);
    expect(old.photos, isEmpty);
  });

  test(
    'a price is seen, sent, agreed, and only then the work starts',
    () async {
      final c = await _container();
      final ctrl = c.read(bookingsControllerProvider.notifier);
      await ctrl.create(_visit());
      Booking now() => c
          .read(bookingsControllerProvider)
          .requireValue
          .firstWhere((b) => b.id == 'kq');

      await ctrl.setStatus(now(), BookingStatus.accepted);
      expect(now().awaitsQuote, isTrue);
      await expectLater(
        ctrl.setStatus(now(), BookingStatus.inProgress),
        throwsA(isA<AppFailure>()),
      );

      await ctrl.sendQuote(now(), amount: 45000, days: 12, note: '৩ রুম রং');
      expect((now().awaitsAnswer, now().total), (true, 0));

      await ctrl.agreeQuote(now());
      expect(
        (now().quoteAgreed, now().total, now().lines.single.name),
        (true, 45000, '৩ রুম রং'),
      );
      await ctrl.setStatus(now(), BookingStatus.inProgress);
      expect(now().status, BookingStatus.inProgress);

      final saved = Booking.fromJson(now().toJson());
      expect(
        (saved.quote, saved.quoteDays, saved.materials),
        (true, 12, Materials.withMaterials),
      );
    },
  );

  testWidgets('the customer asks a painter to come and see', (tester) async {
    final c = (await tester.runAsync(_container))!;
    await tester.binding.setSurfaceSize(const Size(412, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: '/b',
      routes: [
        GoRoute(
          path: '/b',
          builder: (_, _) => const BusinessScreen(businessId: 'b26'),
        ),
        GoRoute(
          path: '/bookings',
          builder: (_, _) => const Scaffold(body: Text('OK')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text(Materials.either.forCustomer), findsOneWidget);

    await tester.tap(find.text('এসে দেখে দাম বলুন'));
    await tester.pumpAndSettle();
    expect(find.text('কবে দেখতে আসবেন?'), findsOneWidget);
    expect(find.text('কোন সময়ে?'), findsOneWidget);

    // Who buys the paint must be said first.
    await tester.ensureVisible(find.text('অনুরোধ পাঠান'));
    await tester.tap(find.text('অনুরোধ পাঠান'));
    await tester.pump();
    expect(find.text('মালামাল কে কিনবেন, বেছে নিন'), findsOneWidget);
    expect(
      c.read(bookingsControllerProvider).requireValue.any((b) => b.quote),
      isFalse,
    );
    await tester.pump(const Duration(seconds: 5));

    await tester.ensureVisible(find.text('মিস্ত্রি কিনবেন'));
    await tester.tap(find.text('মিস্ত্রি কিনবেন'));
    await tester.pump();
    await tester.tap(find.text('অনুরোধ পাঠান'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final b = c.read(bookingsControllerProvider).requireValue.first;
    expect(
      (b.quote, b.lines.length, b.materials, b.needsMeals),
      (true, 0, Materials.withMaterials, false),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the customer takes the price from the booking card', (
    tester,
  ) async {
    final c = (await tester.runAsync(() async {
      final c = await _container();
      final ctrl = c.read(bookingsControllerProvider.notifier);
      await ctrl.create(
        _visit(customer: AppConstants.currentUserId, owner: 'owner_b26'),
      );
      final mine = c.read(bookingsControllerProvider).requireValue.first;
      await ctrl.sendQuote(mine, amount: 18000, days: 4);
      return c;
    }))!;
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: BookingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('দাম: ৳১৮,০০০ • ৪ দিনে'), findsOneWidget);
    await tester.tap(find.text('দামে রাজি'));
    await tester.pumpAndSettle();
    final b = c.read(bookingsControllerProvider).requireValue.first;
    expect((b.quoteAgreed, b.total), (true, 18000));
    expect(find.text('দামে রাজি'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a complaint about a business is kept for staff', (tester) async {
    final c = (await tester.runAsync(_container))!;
    await tester.binding.setSurfaceSize(const Size(412, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: BusinessScreen(businessId: 'b27')),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('অভিযোগ করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppConstants.businessReportReasons.first));
    await tester.pump();
    await tester.tap(find.text('রিপোর্ট পাঠান'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final saved =
        c.read(localStorageProvider).getJson(LocalStorage.kReports) as List;
    expect(
      (saved.single['targetType'], saved.single['targetId']),
      ('business', 'b27'),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  group('NID check', () {
    test('accepts the lengths cards have, in Bangla digits too', () {
      expect(cleanNid('১২৩৪ ৫৬৭-৮৯০'), '1234567890');
      expect(nidError('1234567890'), isNull);
      expect(nidError('1234567890123'), isNull);
      expect(nidError('12345678901234567'), isNull);
      expect(nidError('12345'), isNotNull);
      expect(nidError(''), isNotNull);
    });

    test('is sent with three photos and then waits', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final c = await _container();
      final ctrl = c.read(verificationControllerProvider.notifier);
      await c.read(verificationControllerProvider.future);
      await expectLater(
        ctrl.submit(
          nidNumber: '1234567890',
          frontPhoto: '/f.jpg',
          backPhoto: '/b.jpg',
          selfie: null,
        ),
        throwsA(isA<AppFailure>()),
      );
      await ctrl.submit(
        nidNumber: '১২৩৪৫৬৭৮৯০',
        frontPhoto: '/f.jpg',
        backPhoto: '/b.jpg',
        selfie: '/s.jpg',
      );
      final v = c.read(verificationControllerProvider).requireValue;
      expect((v.status, v.maskedNid), (VerifyStatus.pending, '123••••890'));
      // The number is kept encrypted, not with the other settings.
      expect(
          c.read(localStorageProvider).getJson(LocalStorage.kVerification),
          isNot(contains('nidNumber')));
      // It is still there when the app opens again.
      expect(
        (await c.read(verificationRepositoryProvider).fetch()).status,
        VerifyStatus.pending,
      );
    });
  });

  testWidgets('a painter says who buys and offers to come and see', (
    tester,
  ) async {
    final c = (await tester.runAsync(_container))!;
    await tester.binding.setSurfaceSize(const Size(412, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(home: AddBusinessScreen(categoryId: 'paint')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('মালামাল কে কিনবেন?'), findsOneWidget);
    expect(find.text('কাজ দেখে দাম বলি'), findsOneWidget);
    expect(find.text('আগের কাজের ছবি (ঐচ্ছিক)'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'পুটিং ও রং'), findsOneWidget);
  });
}
