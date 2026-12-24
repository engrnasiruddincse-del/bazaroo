import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user =
    '{"id":"u_me","name":"রাশেদ আহমেদ","phone":"01700000000","address":"বাড়ি ১২, রোড ৪, মিরপুর-১০, ঢাকা","joinedAt":"2026-01-01T00:00:00.000"}';

/// Every major route, opened on a small phone with large text, must render
/// without layout overflow or exceptions.
const routes = [
  '/home', '/categories', '/orders', '/my-orders', '/orders?tab=sales', '/profile',
  '/products?section=nearby', '/products?section=popular',
  '/products?category=fish&title=মাছ', '/product/p12', '/product/p5',
  '/work', '/earnings', '/book-trip', '/book-trip?vehicle=truck', '/book-trip?vehicle=nosimon', '/trip/none', '/buyers', '/helpers', '/weather', '/transport', '/prices', '/advice', '/services/van', '/search?q=এসি', '/seller/s4', '/seller/s1', '/seller/u_me', '/new-post?type=need', '/sellers', '/search', '/search?q=আম', '/favorites',
  '/dashboard', '/my-products', '/edit-product/p5', '/add-product',
  '/order/o1001', '/order/o2001', '/chats', '/chat/c1', '/notifications',
  '/cart', '/settings', '/help', '/terms', '/privacy', '/delete-account', '/change-password', '/community', '/post/w1', '/new-post', '/services',
  '/services/mudi', '/services/wood', '/business/b1', '/business/b6',
  '/my-businesses', '/edit-business/my1', '/business/my1', '/services/harvest', '/search?q=আলু', '/search?q=ধান কাটার লোক', '/business/b24', '/business/b21', '/add-business?category=harvest', '/add-business?category=homecake', '/new-post?type=need&text=ধান',
  '/add-business', '/add-business?category=mudi', '/bookings',
  '/verify', '/business/b26', '/business/b27', '/services/paint', '/add-business?category=paint', '/edit-business/my1',
  '/bookings?tab=incoming', '/edit-profile', '/location-permission',
  '/register', '/forgot-password', '/otp?phone=01811111111&purpose=register',
  '/set-password?phone=01811111111&purpose=register', '/profile-setup',
];

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  for (final size in const [Size(340, 640), Size(412, 915)]) {
    for (final scale in const [1.0, 1.3]) {
      testWidgets('all screens render at $size, text ×$scale', (tester) async {
        SharedPreferences.setMockInitialValues({
          LocalStorage.kOnboardingDone: true,
          LocalStorage.kLocationPromptSeen: true,
          LocalStorage.kUserProfile: _user,
          LocalStorage.kSelectedLocation:
              '{"source":"gps","latitude":23.806,"longitude":90.368,"area":"মিরপুর","district":"ঢাকা","division":"ঢাকা"}',
          LocalStorage.kFavorites: ['p12', 'p7'],
          LocalStorage.kMyBusinesses:
              '[{"id":"my1","ownerId":"u_me","name":"আমার মিষ্টি ও পিঠার দোকান","categoryId":"homecake","kind":"shop","phone":"01700000000","area":"মিরপুর","district":"ঢাকা","isOpen":false,"offerings":[{"id":"o1","name":"রসমালাই","price":450,"unit":"কেজি"}]}]',
        });
        FlutterSecureStorage.setMockInitialValues({});
        final sp = await SharedPreferences.getInstance();
        await tester.binding.setSurfaceSize(size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
          child: const BazarooApp(),
        ));
        await tester.runAsync(() => GoogleFonts.pendingFonts());
        await tester.pump(const Duration(milliseconds: 2100));
        await tester.pump(const Duration(seconds: 1));

        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        for (final r in routes) {
          router.go(r);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 800));
          await tester.pump(const Duration(milliseconds: 800));
          final error = tester.takeException();
          expect(error, isNull, reason: 'route $r threw: $error');
          // Scroll the main scrollable to surface lower sections too.
          final scrollables = find.byType(Scrollable);
          if (scrollables.evaluate().isNotEmpty) {
            await tester.drag(scrollables.first, const Offset(0, -1200),
                warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull, reason: 'route $r (scrolled)');
          }
        }
        // Let the splash/OTP/chat timers finish.
        await tester.pump(const Duration(seconds: 61));
      });
    }
  }
}
