import 'dart:async';

import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/services/location_service.dart';
import 'package:bazaroo/core/services/map_service.dart';
import 'package:bazaroo/core/services/speech_input.dart';
import 'package:bazaroo/core/services/speech_output.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/utils/bn_format.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/models/spot.dart';
import 'package:bazaroo/features/maps/places.dart';
import 'package:bazaroo/features/work/trip_screens.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/core/config/app_config.dart';
import 'package:bazaroo/core/constants/commission.dart';
import 'package:bazaroo/features/orders/delivery_quote.dart';
import 'package:bazaroo/data/models/job.dart';
import 'package:bazaroo/features/work/earnings.dart';
import 'package:bazaroo/features/work/jobs_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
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

const _home = LatLng(23.8069, 90.3687);
const _station = LatLng(23.7319, 90.4262);

class _Gps extends LocationService {
  _Gps(this.at);
  final LatLng? at;
  @override
  Future<GpsResult> getCurrentPosition() async => at == null
      ? const GpsResult(GpsStatus.denied)
      : GpsResult(GpsStatus.success,
          position: Position(
              latitude: at!.latitude, longitude: at!.longitude,
              timestamp: DateTime(2026), accuracy: 5, altitude: 0,
              altitudeAccuracy: 0, heading: 0, headingAccuracy: 0,
              speed: 0, speedAccuracy: 0));
}

class _Maps extends MapService {
  bool offline = false;
  @override
  Future<List<Spot>> search(String query, {LatLng? near}) async {
    if (offline) throw Exception('offline');
    return const [Spot(name: 'কমলাপুর', detail: 'ঢাকা', at: _station)];
  }

  @override
  Future<Spot?> nameOf(LatLng at) async =>
      Spot(name: 'মিরপুর-১০', detail: 'ঢাকা', at: at);
  @override
  Future<TripRoute> route(LatLng from, LatLng to) async =>
      TripRoute(km: 12.8, minutes: 65, points: [from, to]);
}

void main() {
  late _Voice voice;
  late _Maps maps;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  Future<ProviderContainer> open(WidgetTester tester, String route,
      {Map<String, Object> saved = const {}, LatLng? gps = _home,
      List<Override> more = const []}) async {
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
    maps = _Maps();
    await tester.binding.setSurfaceSize(const Size(400, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...more,
        sharedPreferencesProvider.overrideWithValue(sp),
        locationServiceProvider.overrideWithValue(_Gps(gps)),
        mapServiceProvider.overrideWithValue(maps),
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
    expect(Pricing.tripFare('ridecng', 7.5, city: true, minutes: 20), 220);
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
    await tester.tap(find.textContaining('ভাড়ায় রাজি').first);
    await settle(tester);
    expect(c.read(myJobsProvider), isEmpty);
    expect(c.read(jobsControllerProvider).requireValue.every((j) => j.offers.isEmpty), isTrue);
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

  Future<void> chooseStation(WidgetTester tester) async {
    await tester.tap(find.text('কোথায় যাবেন?'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'কমলা');
    await settle(tester);
    await tester.tap(find.text('কমলাপুর'));
    await settle(tester);
  }

  testWidgets('a trip needs only the destination, then runs to the rating',
      (tester) async {
    final c = await open(tester, '/book-trip?vehicle=ridecng');
    expect(find.text('মিরপুর-১০, ঢাকা'), findsOneWidget, reason: 'from GPS');
    await chooseStation(tester);
    expect(find.textContaining('১২.৮ কিমি •'), findsOneWidget);
    expect(find.textContaining('১ ঘণ্টা ৫ মিনিট'), findsOneWidget);
    expect(find.text('৳২৫০'), findsOneWidget, reason: 'bike fare');
    expect(find.text('নসিমন ও করিমন'), findsNothing, reason: 'in Dhaka');
    expect(find.textContaining('৬৫ মিনিট ৳৬৫'), findsOneWidget);
    expect(find.text('এই দামে চালক পাওয়া সহজ'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byTooltip('দাম কমান'));
      await tester.pump();
    }
    expect(find.text('কম দাম, চালক না-ও পেতে পারেন'), findsOneWidget);
    await tester.tap(find.text('চালক খুঁজুন • ৳৩২০'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);

    Job trip() => c.read(myTripsProvider).single;
    expect((trip().price, trip().km, trip().status),
        (320, 12.8, JobStatus.open));
    expect(trip().suggested, 370);
    expect(trip().offers.map((o) => o.price), [370, 390, 430]);
    expect(find.text('আপনার দামে রাজি'), findsNothing);
    expect(trip().startCode, matches(RegExp(r'^\d{4}$')));
    expect(c.read(savedPlacesProvider).recent.single.name, 'কমলাপুর');

    // Offering more makes a driver agree.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('দাম বাড়ান'));
      await tester.pump();
    }
    await tester.tap(find.text('নতুন দাম জানান'));
    await settle(tester);
    expect(trip().price, 350);
    expect(find.text('আপনার দামে রাজি'), findsOneWidget);
    expect(Job.fromJson(trip().toJson()).offers, hasLength(3));

    await tester.tap(find.text('এই চালককে নিন').first);
    await settle(tester);
    await tester.tap(find.text('হ্যাঁ, যাব'));
    await settle(tester);
    expect((trip().status, trip().price, trip().offers.length),
        (JobStatus.accepted, 350, 0));
    expect(find.text('ঢাকা মেট্রো-থ ১১-১২৩৪'), findsOneWidget);
    expect(find.text('যাত্রা শুরুর কোড'), findsOneWidget);
    expect(find.text('বিপদে ৯৯৯ এ কল করুন'), findsOneWidget);
    final message = tripMessage(trip());
    expect(message, contains('ঢাকা মেট্রো-থ'));
    expect(message, isNot(contains(trip().startCode)));

    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('ডেমো: পরের ধাপ দেখুন'));
      await tester.tap(find.text('ডেমো: পরের ধাপ দেখুন'));
      await settle(tester);
    }
    expect(trip().status, JobStatus.done);
    await tester.tap(find.byTooltip('৪ তারা'));
    await tester.pump();
    await tester.tap(find.text('রেটিং দিন'));
    await settle(tester);
    expect(trip().rating, 4);
    expect(find.text('আপনার রেটিং'), findsOneWidget);
    // Everything survives being saved.
    final copy = Job.fromJson(trip().toJson());
    expect((copy.rating, copy.workerPlate, copy.pickupAt, copy.startCode),
        (4, trip().workerPlate, _home, trip().startCode));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('cancelling a trip asks why', (tester) async {
    final c = await open(tester, '/book-trip');
    await chooseStation(tester);
    await tester.tap(find.textContaining('চালক খুঁজুন'));
    await settle(tester);
    await tester.tap(find.text('যাত্রা বাতিল করুন'));
    await settle(tester);
    await tester.tap(find.text('এখন আর যাব না'));
    await settle(tester);
    final trip = c.read(myTripsProvider).single;
    expect((trip.status, trip.cancelReason),
        (JobStatus.cancelled, 'এখন আর যাব না'));
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('without GPS or internet a place can still be chosen',
      (tester) async {
    await open(tester, '/book-trip', gps: null, saved: {
      LocalStorage.kSelectedLocation:
          '{"source":"manual","latitude":23.7,"longitude":90.4,"district":"ঢাকা","isApproximate":true}',
    });
    expect(find.text('চেপে জায়গা বেছে নিন'), findsOneWidget,
        reason: 'the middle of a district is not a pickup point');
    maps.offline = true;
    await tester.tap(find.text('কোথা থেকে'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'গাজী');
    await settle(tester);
    expect(find.textContaining('ইন্টারনেট থেকে জায়গা খোঁজা যাচ্ছে না'),
        findsOneWidget);
    await tester.tap(find.text('গাজীপুর'));
    await settle(tester);
    expect(find.textContaining('গাজীপুর'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('home is saved once from the map', (tester) async {
    final c = await open(tester, '/book-trip');
    await tester.tap(find.text('কোথায় যাবেন?'));
    await settle(tester);
    await tester.tap(find.text('বাসা'));
    await settle(tester);
    await tester.tap(find.text('এই জায়গাটি নিন'));
    await settle(tester);
    expect(c.read(savedPlacesProvider).slots[SavedSlot.home]!.name,
        'মিরপুর-১০');
    expect(find.text('গাড়ি ডাকুন'), findsWidgets);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a driver sees the nearest work first and needs the code',
      (tester) async {
    final c = await open(tester, '/work', saved: {
      LocalStorage.kWorkerProfile:
          '{"riderType":"student","vehicleId":"ride","plate":"ঢাকা মেট্রো-হ ১","online":true}',
    });
    expect(find.textContaining('আপনার থেকে প্রায় ৫০ মিটার'), findsOneWidget);
    final first = tester.getTopLeft(find.text('বাইক রাইড')).dy;
    expect(first, lessThan(tester.getTopLeft(find.text('টমেটো × ৫ কেজি')).dy));
    // The passenger said 100, the app 110. This driver wants 120.
    await tester.tap(find.text('অন্য দাম বলুন').first);
    await settle(tester);
    await tester.tap(find.byTooltip('দাম বাড়ান'));
    await tester.pump();
    expect(find.textContaining('আপনি পাবেন ৳১০৮'), findsOneWidget);
    await tester.tap(find.text('এই দাম জানান'));
    await settle(tester);
    expect(find.textContaining('আপনি ৳১২০ বলেছেন'), findsOneWidget);
    expect(c.read(myJobsProvider), isEmpty, reason: 'the passenger decides');
    await tester.tap(find.text('ডেমো: যাত্রী রাজি হলেন'));
    await settle(tester);
    expect(c.read(myJobsProvider).single.price, 120);
    expect(find.text('যাত্রীর কাছে যাওয়ার পথ'), findsOneWidget);
    Job trip() => c.read(myJobsProvider).single;
    expect(trip().workerPlate, 'ঢাকা মেট্রো-হ ১');

    Future<void> enter(String code) async {
      await tester.tap(find.text('যাত্রা শুরু'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), code);
      await tester.tap(find.text('যাত্রা শুরু').last);
      await settle(tester);
    }

    await enter('9999');
    expect(trip().status, JobStatus.accepted);
    expect(find.textContaining('কোডটি মিলছে না'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    await enter('১২৩৪');
    expect(trip().status, JobStatus.started);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a driver must give the vehicle number', (tester) async {
    final c = await open(tester, '/work');
    await tester.tap(find.text('বাইক রাইড'));
    await tester.pump();
    await tester.ensureVisible(find.text('কাজ শুরু করুন'));
    await tester.tap(find.text('কাজ শুরু করুন'));
    await settle(tester);
    expect(find.textContaining('গাড়ির নম্বর দিন'), findsOneWidget);
    expect(c.read(availableJobsProvider), isEmpty);
    await tester.pump(const Duration(seconds: 10));
  });

  test('fares: village and city, lowest fare and allowed range', () {
    expect(Pricing.tripFare('ride', 0.5), 50, reason: 'never below minimum');
    expect(Pricing.tripFare('ride', 5, minutes: 40), 100,
        reason: 'no waiting in traffic outside cities');
    expect(Pricing.tripFare('ride', 5, minutes: 40, city: true), 120);
    expect(Pricing.fareRange(110), (low: 90.0, high: 140.0, step: 10.0));
    expect(Pricing.fareRange(50), (low: 40.0, high: 65.0, step: 5.0));
    expect(isCity(const LatLng(23.8069, 90.3687)), isTrue, reason: 'মিরপুর');
    expect(isCity(const LatLng(24.6667, 89.4167)), isFalse, reason: 'শেরপুর');
    expect(Pricing.vehiclesFor(city: false).first, 'easybike');
    for (final id in [
      ...Pricing.vehiclesFor(city: true),
      ...Pricing.vehiclesFor(city: false),
    ]) {
      expect(Pricing.tripFares, contains(id));
    }
  });

  test('delivery depends on distance, weight and district', () {
    (DeliveryMode, double, String?) q(double kg,
        {double? km, bool same = true, double? rough}) {
      final d =
          deliveryQuote(kg: kg, km: km, sameDistrict: same, roughKm: rough);
      return (d.mode, d.fee, d.vehicleId);
    }

    expect(q(1, km: 1), (DeliveryMode.rider, 80, null));
    expect(q(2, km: 8), (DeliveryMode.rider, 110, null));
    expect(q(5), (DeliveryMode.rider, 125, null));
    expect(q(40, km: 5), (DeliveryMode.vehicle, 180, 'van'));
    expect(q(1000, km: 10), (DeliveryMode.vehicle, 1300, 'truck'));
    expect(q(1, same: false), (DeliveryMode.courier, 150, null));
    expect(q(10, km: 200), (DeliveryMode.courier, 350, null));
    expect(q(400, same: false, rough: 200),
        (DeliveryMode.vehicle, 10800, 'truck'));
    expect(q(400, same: false).$1, DeliveryMode.none);
    // More weight never costs less.
    for (final km in [2.0, 10.0, 25.0]) {
      var last = 0.0;
      for (var kg = 1.0; kg < 400; kg++) {
        final fee = q(kg, km: km).$2;
        expect(fee, greaterThanOrEqualTo(last), reason: '$kg kg, $km km');
        last = fee;
      }
    }
  });

  test('reads place search, only Bangladesh and no doubles', () {
    Map<String, Object> f(String name, String country) => {
          'properties': {
            'name': name, 'city': 'ঢাকা', 'state': 'ঢাকা', //
            'countrycode': country,
          },
          'geometry': {'coordinates': [90, 23.5]},
        };
    final spots = MapService.spotsFrom({
      'features': [f('কমলাপুর', 'BD'), f('কমলাপুর', 'BD'), f('আগরতলা', 'IN')],
    });
    expect(Bn.normalize('সড\u09BCক'), 'স\u09DCক');
    expect(spots.single.label, 'কমলাপুর, ঢাকা');
    expect(spots.single.at, const LatLng(23.5, 90));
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

  testWidgets('goods for another district go by courier', (tester) async {
    final c = await open(tester, '/product/p12', saved: {
      LocalStorage.kSelectedLocation:
          '{"source":"gps","latitude":25.74,"longitude":89.25,"area":"রংপুর","district":"রংপুর","division":"রংপুর"}',
      LocalStorage.kReadOrders: false,
    });
    await tester.tap(find.textContaining('অর্ডার করুন').last);
    await settle(tester);
    expect(find.text('অন্য জেলা, তাই কুরিয়ারে যাবে'), findsOneWidget);
    expect(find.textContaining('পথে নষ্ট হতে পারে'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'রংপুর সদর');
    await tester.tap(find.text('অর্ডার নিশ্চিত করুন'));
    await settle(tester);
    final order = c.read(purchasesProvider).requireValue.first;
    expect((order.byCourier, order.homeDelivery), (true, true));
    final copy = Order.fromJson(order.toJson());
    expect(copy.byCourier, isTrue);

    // No rider is looked for, and the slip number reaches the buyer.
    final orders = c.read(ordersControllerProvider.notifier);
    unawaited(orders.updateStatus(order.id, OrderStatus.readyForPickup));
    await settle(tester);
    expect(c.read(orderJobProvider(order.id)), isNull);
    unawaited(orders.updateStatus(order.id, OrderStatus.shipped,
        courierSlip: 'সুন্দরবন, রসিদ নম্বর ১২৩'));
    await settle(tester);
    expect(c.read(orderByIdProvider(order.id))!.courierSlip, contains('১২৩'));
    await tester.tap(find.text('অর্ডার দেখুন'));
    await settle(tester);
    expect(find.textContaining('সুন্দরবন'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('with bargaining off the fare is final', (tester) async {
    final c = await open(tester, '/book-trip?vehicle=ridecng', more: [
      appConfigProvider.overrideWithValue(const AppConfig(
          environment: AppEnvironment.demo,
          apiBaseUrl: '',
          useMockData: true,
          bargaining: false)),
    ]);
    await chooseStation(tester);
    expect(find.byTooltip('দাম কমান'), findsNothing);
    await tester.tap(find.text('চালক খুঁজুন • ৳৩৭০'));
    await settle(tester);
    final trip = c.read(myTripsProvider).single;
    expect((trip.price, trip.suggested, trip.offers.length), (370, null, 0));
    expect(find.text('ডেমো: পরের ধাপ দেখুন'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });
}
