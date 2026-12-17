import 'dart:async';

import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/services/speech_input.dart';
import 'package:bazaroo/core/services/speech_output.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/models/order.dart';
import 'package:bazaroo/data/models/product.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/orders/orders_controller.dart';
import 'package:bazaroo/features/products/products_controller.dart';
import 'package:bazaroo/features/seller_mode/family_helpers.dart';
import 'package:bazaroo/features/weather/weather.dart';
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

  testWidgets('one spoken sentence becomes a published product',
      (tester) async {
    final c = await open(tester, '/add-product?voice=1');
    await settle(tester);
    expect(find.widgetWithText(TextField, 'ডিম'), findsOneWidget);
    expect(find.widgetWithText(TextField, '২০'), findsOneWidget);
    expect(find.widgetWithText(TextField, '১২'), findsOneWidget);
    expect(voice.said.last, contains('১২ টাকা'));

    await tester.ensureVisible(find.text('প্রকাশ করুন'));
    await tester.tap(find.text('প্রকাশ করুন'));
    await settle(tester);
    final p = c.read(myProductsProvider).firstWhere((p) => p.name == 'ডিম');
    expect((p.quantity, p.price, p.unit), (20, 12, 'পিস'));
    expect(p.categoryId, 'poultry');
    expect(p.description, contains('ডিম বিক্রি করছি'));
    expect(p.description, contains('মিরপুর'));
    expect(c.read(localStorageProvider).has(LocalStorage.kSellDraft), isFalse);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('sample order is read once and done in three steps',
      (tester) async {
    final c = await open(tester, '/home');
    await tester.tap(find.textContaining('বেচব'));
    await settle(tester);
    expect(find.text('আমার দোকান'), findsOneWidget);
    voice.said.clear();

    final sales = c.read(salesProvider).requireValue.map((o) => o.id).toSet();
    await tester.ensureVisible(find.text('নমুনা অর্ডার এনে দেখুন'));
    await tester.tap(find.text('নমুনা অর্ডার এনে দেখুন'));
    await settle(tester);
    Order sample() => c
        .read(salesProvider)
        .requireValue
        .firstWhere((o) => !sales.contains(o.id));
    expect(voice.said, hasLength(1));
    expect(voice.said.single, contains('নতুন অর্ডার এসেছে। ডেমো গ্রাহক'));

    final card = find.byKey(ValueKey(sample().id));
    for (final (label, status) in const [
      ('পণ্য প্রস্তুত', OrderStatus.readyForPickup),
      ('নিজে পৌঁছে দিয়েছি', OrderStatus.delivered),
    ]) {
      final button = find.descendant(
          of: card, matching: find.widgetWithText(FilledButton, label));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await settle(tester);
      expect(sample().status, status);
    }
    expect(voice.said, hasLength(1), reason: 'never read twice');
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('reading aloud can be turned off', (tester) async {
    final c = await open(tester, '/home', saved: {
      LocalStorage.kSellerMode: true,
      LocalStorage.kReadOrders: false,
    });
    // Not awaited: the mock delay only passes while pumping.
    unawaited(c.read(ordersControllerProvider.notifier).addSampleSale());
    await settle(tester);
    expect(find.textContaining('ডেমো গ্রাহক'), findsWidgets);
    expect(voice.said, isEmpty);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('one tap marks a product sold out, and it can be undone',
      (tester) async {
    final c = await open(tester, '/my-products');
    final p = c.read(myProductsProvider).firstWhere((p) => p.isActive);
    ProductStatus status() =>
        c.read(myProductsProvider).firstWhere((x) => x.id == p.id).status;
    await tester.tap(find.widgetWithText(OutlinedButton, 'বিক্রি শেষ').first);
    await settle(tester);
    expect(status(), ProductStatus.soldOut);
    expect(
        c.read(activeProductsProvider).requireValue.any((x) => x.id == p.id),
        isFalse);
    await tester.tap(find.text('ফিরিয়ে নিন'));
    await settle(tester);
    expect(status(), ProductStatus.active);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a family helper is added with chosen rights', (tester) async {
    final c = await open(tester, '/helpers');
    await tester.tap(find.text('সাহায্যকারী যোগ করুন'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'সুমি');
    await tester.enterText(find.byType(TextFormField).at(1), '০১৮১২৩৪৫৬৭৮');
    await tester.tap(find.text('মেসেজের উত্তর দেওয়া'));
    await tester.pump();
    await tester.tap(find.text('সংরক্ষণ করুন'));
    await settle(tester);
    final h = c.read(familyHelpersProvider).single;
    expect(h.phone, '01812345678');
    expect(h.rights, {HelperRight.orders, HelperRight.messages});
    expect(find.text('সুমি'), findsOneWidget);
  });

  test('weather: the first dangerous day is the alert', () {
    Map<String, dynamic> day(List<int> codes, List<int> rain) => {
          'current': {'temperature_2m': 28.4},
          'daily': {
            'time': ['2026-06-01', '2026-06-02'],
            'weather_code': codes,
            'temperature_2m_max': [32, 31],
            'temperature_2m_min': [25, 24],
            'precipitation_probability_max': rain,
            'wind_gusts_10m_max': [20, null],
          },
        };
    expect(Weather.fromJson(day([0, 2], [5, 10])).alert, isNull);
    expect(Weather.fromJson(day([0, 95], [5, 90])).alert!.$1, 'আগামীকাল');
    expect(Weather.fromJson(day([61, 95], [70, 90])).alert!.$2,
        contains('বৃষ্টির সম্ভাবনা ৭০%'));
  });
}
