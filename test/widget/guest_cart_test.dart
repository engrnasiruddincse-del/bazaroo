import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_flow_test.dart' show pumpApp;

const _user =
    '{"id":"u_me","name":"রাশেদ আহমেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  testWidgets('a guest looks around, and signs in only to order',
      (tester) async {
    await pumpApp(tester, {
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
    });
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('অ্যাকাউন্ট ছাড়া ঘুরে দেখুন'));
    await tester.tap(find.text('অ্যাকাউন্ট ছাড়া ঘুরে দেখুন'));
    await _settle(tester);
    expect(find.text('কী করতে চান?'), findsOneWidget);

    _router(tester).push('/product/p12');
    await _settle(tester);
    await tester.tap(find.text('অর্ডার করুন'));
    await _settle(tester);
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '01700000000');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.text('প্রবেশ করুন').last);
    await _settle(tester);
    // Back on the product, not thrown to home.
    expect(find.text('অর্ডার করুন'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a personal page sends a guest to sign in', (tester) async {
    await pumpApp(tester, {
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
      LocalStorage.kGuest: true,
    });
    await tester.pump(const Duration(milliseconds: 2100));
    await _settle(tester);
    expect(find.text('কী করতে চান?'), findsOneWidget);
    _router(tester).push('/orders');
    await _settle(tester);
    expect(find.text('পাসওয়ার্ড ভুলে গেছেন?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('product → cart → order empties the cart', (tester) async {
    await pumpApp(tester, {
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
      LocalStorage.kUserProfile: _user,
    });
    await tester.pump(const Duration(milliseconds: 2100));
    await _settle(tester);
    _router(tester).push('/product/p12');
    await _settle(tester);
    await tester.tap(find.text('কার্টে'));
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester);
    _router(tester).push('/cart');
    await _settle(tester);
    await tester.tap(find.text('অর্ডার করুন').last);
    await _settle(tester);
    await tester.ensureVisible(find.text('অর্ডার নিশ্চিত করুন'));
    await _settle(tester);
    await tester.tap(find.text('অর্ডার নিশ্চিত করুন'));
    await _settle(tester);
    expect(find.text('অর্ডার সম্পন্ন হয়েছে!'), findsOneWidget);
    await tester.tap(find.text('কেনাকাটা চালিয়ে যান'));
    await _settle(tester);
    expect(find.text('কার্ট খালি'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}
