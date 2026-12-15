import 'dart:async';

import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/services/speech_input.dart';
import 'package:bazaroo/core/services/speech_output.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/core/constants/commission.dart';
import 'package:bazaroo/data/models/job.dart';
import 'package:bazaroo/features/work/earnings.dart';
import 'package:bazaroo/features/work/jobs_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Voice extends SpeechOutput {
  final said = <String>[];
  @override
  Future<void> speak(String text, {bool interrupt = true}) async =>
      said.add(text);
  @override
  Future<void> stop() async {}
}

class _Ear implements SpeechInput {
  _Ear(this.sentence);
  final String sentence;
  @override
  Future<void> start(
      {required void Function(String) onText,
      required void Function() onEnd,
      required void Function(String) onError,
      Duration pause = Duration.zero}) async {
    onText(sentence);
    onEnd();
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

void main() {
  late _Voice voice;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  Future<ProviderContainer> open(WidgetTester tester, String route,
      {Map<String, Object> saved = const {}}) async {
    SharedPreferences.setMockInitialValues({
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
      LocalStorage.kUserProfile:
          '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"","joinedAt":"2026-01-01T00:00:00.000"}',
      LocalStorage.kSelectedLocation:
          '{"source":"gps","latitude":23.806,"longitude":90.368,"area":"মিরপুর","district":"ঢাকা","division":"ঢাকা"}',
      ...saved,
    });
    FlutterSecureStorage.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    voice = _Voice();
    await tester.binding.setSurfaceSize(const Size(400, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        speechOutputProvider.overrideWithValue(voice),
        speechInputProvider
            .overrideWithValue(_Ear('আমার ২০টি ডিম আছে, প্রতিটি ১২ টাকা')),
      ],
      child: const BazarooApp(),
    ));
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pump(const Duration(seconds: 1));
    final context = tester.element(find.byType(Scaffold).first);
    final container = ProviderScope.containerOf(context);
    GoRouter.of(context).go(route);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    return container;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 800));
    }
  }

  const worker =
      '{"riderType":"student","vehicleId":"ridecng","plate":"","online":true}';

  test('the agreed splits', () {
    for (final (work, gross, share) in const [
      (PaidWork.delivery, 80.0, 20.0),
      (PaidWork.service, 1000.0, 100.0),
      (PaidWork.trip, 200.0, 20.0),
    ]) {
      expect(work.commissionOn(gross), share);
      expect(work.earningsOn(gross), gross - share);
    }
    expect(Pricing.tripFare('ridecng', 7.5), 200);
  });

  testWidgets('sign up as rider, deliver, and see the income', (tester) async {
    final c = await open(tester, '/work');
    await tester.tap(find.text('ছাত্র রাইডার'));
    await tester.pump();
    await tester.ensureVisible(find.text('কাজ শুরু করুন'));
    await tester.tap(find.text('কাজ শুরু করুন'));
    await settle(tester);
    expect(c.read(availableJobsProvider).every((j) => j.isDelivery), isTrue);

    await tester.tap(find.text('কাজটি নেব').first);
    await settle(tester);
    final id = c.read(myJobsProvider).single.id;
    for (final label in ['পণ্য নিলাম', 'পৌঁছে দিলাম']) {
      await tester.tap(find.text(label));
      await settle(tester);
    }
    expect(c.read(jobByIdProvider(id))!.status, JobStatus.done);
    final e = c.read(earningsProvider);
    expect((e.total, e.owed), (60, 20));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('no new work while too much commission is owed', (tester) async {
    final c = await open(tester, '/work', saved: {
      LocalStorage.kWorkerProfile: worker,
      LocalStorage.kCommissionPaid: -Pricing.maxOwed,
    });
    await tester.tap(find.text('কাজটি নেব').first);
    await settle(tester);
    expect(c.read(myJobsProvider), isEmpty);
    expect(find.textContaining('শোধ করলে আবার কাজ'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a rider finishing the delivery finishes the order',
      (tester) async {
    final c = await open(tester, '/home', saved: {
      LocalStorage.kWorkerProfile: worker,
      LocalStorage.kReadOrders: false,
    });
    final before = c.read(salesProvider).requireValue.map((o) => o.id).toSet();
    unawaited(c.read(ordersControllerProvider.notifier).addSampleSale());
    await settle(tester);
    Order order() => c
        .read(salesProvider)
        .requireValue
        .firstWhere((o) => !before.contains(o.id));
    Job? job() => c.read(orderJobProvider(order().id));
    expect(job(), isNull);
    unawaited(c
        .read(ordersControllerProvider.notifier)
        .updateStatus(order().id, OrderStatus.readyForPickup));
    await settle(tester);
    expect(job()!.status, JobStatus.open);
    expect(c.read(availableJobsProvider).any((j) => j.id == job()!.id), isFalse,
        reason: 'a seller is not offered their own delivery');

    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/order/${order().id}');
    await settle(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('ডেমো: পরের ধাপ দেখুন'));
      await settle(tester);
    }
    expect(order().status, OrderStatus.delivered);
    expect(c.read(earningsProvider).items, isEmpty);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('calling off an order calls off its delivery', (tester) async {
    final c = await open(tester, '/home',
        saved: {LocalStorage.kReadOrders: false});
    final before = c.read(salesProvider).requireValue.map((o) => o.id).toSet();
    final orders = c.read(ordersControllerProvider.notifier);
    unawaited(orders.addSampleSale());
    await settle(tester);
    final id = c
        .read(salesProvider)
        .requireValue
        .firstWhere((o) => !before.contains(o.id))
        .id;
    unawaited(orders.updateStatus(id, OrderStatus.readyForPickup));
    await settle(tester);
    final job = c.read(orderJobProvider(id))!.id;
    unawaited(orders.updateStatus(id, OrderStatus.cancelled));
    await settle(tester);
    expect(c.read(jobByIdProvider(job))!.status, JobStatus.cancelled);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('book a trip with the fare shown first', (tester) async {
    final c = await open(tester, '/book-trip?vehicle=ridecng');
    await tester.enterText(find.byType(TextFormField).at(1), 'কমলাপুর');
    await tester.tap(find.text('৫ কিমি'));
    await tester.pump();
    expect(find.text('৳১৫০'), findsOneWidget);
    await tester.tap(find.text('চালক খুঁজুন'));
    await settle(tester);
    final trip = c.read(myTripsProvider).single;
    expect((trip.price, trip.status), (150, JobStatus.open));
    expect(find.text('চালক খোঁজা হচ্ছে'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('collecting the goods yourself costs no delivery',
      (tester) async {
    final c = await open(tester, '/product/p12');
    await tester.tap(find.textContaining('অর্ডার করুন').last);
    await settle(tester);
    await tester.tap(find.text('নিজে নিয়ে আসব'));
    await tester.pump();
    await tester.tap(find.text('অর্ডার নিশ্চিত করুন'));
    await settle(tester);
    expect(c.read(purchasesProvider).requireValue.first.homeDelivery, isFalse);
    await tester.pump(const Duration(seconds: 10));
  });
}
