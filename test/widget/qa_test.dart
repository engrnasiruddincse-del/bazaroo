import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/utils/banglish.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/mock_data/mock_categories.dart';
import 'package:bazaroo/data/mock_data/mock_products.dart';
import 'package:bazaroo/data/mock_data/mock_services.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/products/product_filter.dart';
import 'package:bazaroo/features/search/shop_search.dart';
import 'package:bazaroo/features/services/screens/add_business_screen.dart';
import 'package:bazaroo/features/services/share_business.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user =
    '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => AppImage.networkEnabled = false);

  group('Banglish search', () {
    test('turns English letters into the Bangla word, in any spelling', () {
      expect(toBanglaQuery('alu'), 'আলু');
      expect(toBanglaQuery('Aaloo'), 'আলু');
      expect(toBanglaQuery('chaal'), 'চাল');
      expect(toBanglaQuery('peyaz'), 'পেঁয়াজ');
      expect(toBanglaQuery('rong mistri'), 'রং মিস্ত্রি');
      expect(toBanglaQuery('dhan kata lok'), 'ধান কাটা লোক');
      expect(toBanglaQuery('egg'), 'ডিম');
      expect(toBanglaQuery('mishti doi'), 'মিষ্টি দই');
      // Bangla stays as it is; unknown words are kept.
      expect(toBanglaQuery('আলু'), 'আলু');
      expect(toBanglaQuery('WhatsApp'), 'WhatsApp');
      expect(toBanglaQuery('alu ৫ কেজি'), 'আলু ৫ কেজি');
    });

    test('finds products, services and shops', () {
      final potatoes = mockProducts
          .where((p) => matchesQuery(p, 'alu', mockCategories))
          .toList();
      expect(potatoes, isNotEmpty);
      expect(potatoes.every((p) => matchesQuery(p, 'আলু', mockCategories)),
          isTrue);
      final paint = mockServiceCategories.firstWhere((c) => c.id == 'paint');
      expect(matchesServiceCategory(paint, 'rong mistri'), isTrue);
      expect(matchesServiceCategory(paint, 'painter'), isTrue);
      final hits =
          searchShops(mockBusinesses, mockServiceCategories, 'dhan katar lok');
      expect(hits.map((h) => h.business.id), contains('b21'));
    });
  });

  test('a shared business page says who, where, what it costs and how to call',
      () {
    final b = mockBusinesses.firstWhere((b) => b.id == 'b26');
    final cat = mockServiceCategories.firstWhere((c) => c.id == 'paint');
    final text = businessMessage(b, cat);
    for (final part in [
      'রাসেল রং ঘর', 'রং মিস্ত্রি', 'যাচাই করা', 'মিরপুর-১২',
      'রং মিস্ত্রি, সারাদিন: ৳৯০০ / জন', '০১৭০০০০০০০০', 'বাজারু অ্যাপে',
    ]) {
      expect(text, contains(part));
    }
  });

  group('leaving a form', () {
    Future<GoRouter> open(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({LocalStorage.kUserProfile: _user});
      final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
      await tester.binding.setSurfaceSize(const Size(412, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('বাইরে'))),
        GoRoute(
            path: '/add',
            builder: (_, _) => const AddBusinessScreen(categoryId: 'paint')),
      ]);
      await tester.pumpWidget(ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(routerConfig: router),
      ));
      router.push('/add');
      await tester.pumpAndSettle();
      return router;
    }

    Future<void> back(WidgetTester tester) async {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    testWidgets('untouched, it closes at once', (tester) async {
      await open(tester);
      await back(tester);
      expect(find.text('বাইরে'), findsOneWidget);
    });

    testWidgets('with typed work, it asks first', (tester) async {
      await open(tester);
      await tester.enterText(
          find.widgetWithText(TextFormField, 'ব্যবসা বা দোকানের নাম'),
          'রাসেল রং ঘর');
      await back(tester);
      expect(find.text('না রেখে বের হবেন?'), findsOneWidget);

      await tester.tap(find.text('থাকুন'));
      await tester.pumpAndSettle();
      expect(find.text('রাসেল রং ঘর'), findsOneWidget);

      await back(tester);
      await tester.tap(find.text('বের হয়ে যান'));
      await tester.pumpAndSettle();
      expect(find.text('বাইরে'), findsOneWidget);
    });
  });
}
