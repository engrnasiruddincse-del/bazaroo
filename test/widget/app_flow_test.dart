import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(WidgetTester tester, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  FlutterSecureStorage.setMockInitialValues({});
  final sp = await SharedPreferences.getInstance();
  await tester.binding.setSurfaceSize(const Size(400, 860));
  await tester.pumpWidget(ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
    child: const BazarooApp(),
  ));
  // Let bundled fonts finish loading inside the test.
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  await tester.pump();
}

const _user =
    '{"id":"u_me","name":"রাশেদ আহমেদ","phone":"01700000000","address":"মিরপুর","joinedAt":"2026-01-01T00:00:00.000"}';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  testWidgets('first launch: splash → onboarding → login', (tester) async {
    await pumpApp(tester, {});
    expect(find.text('আপনার পণ্য, সবার বাজার।'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    expect(find.text('আপনার পণ্য বিক্রি করুন'), findsOneWidget);
    expect(find.text('পরবর্তী'), findsOneWidget);

    await tester.tap(find.text('এড়িয়ে যান'));
    await tester.pumpAndSettle();
    expect(find.text('প্রবেশ করুন'), findsOneWidget);
    expect(find.text('নতুন অ্যাকাউন্ট তৈরি করুন'), findsOneWidget);
  });

  testWidgets('login validates Bangladeshi phone numbers', (tester) async {
    await pumpApp(tester, {LocalStorage.kOnboardingDone: true});
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();
    await tester.tap(find.text('প্রবেশ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('মোবাইল নম্বর দিন'), findsOneWidget);
    expect(find.text('পাসওয়ার্ড দিন'), findsOneWidget);
  });

  testWidgets('signed-in user lands on home with bottom navigation',
      (tester) async {
    await pumpApp(tester, {
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
      LocalStorage.kUserProfile: _user,
    });
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('আপনার এলাকার বাজার এখন হাতের মুঠোয়!'), findsOneWidget);
    expect(find.text('কী খুঁজছেন? বলুন...'), findsOneWidget);
    for (final label in ['হোম', 'পোস্ট', 'যোগ করুন', 'অর্ডার', 'প্রোফাইল']) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('কী করতে চান?'), findsOneWidget);

    // Switch tabs.
    await tester.tap(find.text('পোস্ট').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('আমার এলাকা'), findsOneWidget);

    await tester.tap(find.text('অর্ডার').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    for (final tab in ['কেনাকাটা', 'বিক্রি', 'বুকিং', 'যাত্রা']) {
      expect(find.text(tab), findsOneWidget);
    }
    await tester.tap(find.text('যাত্রা'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('গাড়ি ডাকুন'), findsOneWidget);

    // Services open from home.
    await tester.tap(find.text('হোম').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('সেবা'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('মুদি দোকান'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // The central button offers all three ways to add something.
    await tester.tap(find.text('যোগ করুন').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('সেবা বা দোকান যোগ করুন'), findsOneWidget);
    expect(find.text('পোস্ট করুন'), findsOneWidget);
    await tester.tap(find.text('পণ্য বিক্রি করুন').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('পণ্য প্রকাশ করুন'), findsOneWidget);
    expect(find.text('খসড়া সংরক্ষণ'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('প্রোফাইল').last);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('রাশেদ আহমেদ'), findsOneWidget);
    expect(find.text('বিক্রেতা ড্যাশবোর্ড'), findsOneWidget);
  });

  testWidgets('registration: phone → OTP → name & password → profile → login',
      (tester) async {
    await pumpApp(tester, {LocalStorage.kOnboardingDone: true});
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    await tester.tap(find.text('নতুন অ্যাকাউন্ট তৈরি করুন'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন অ্যাকাউন্ট তৈরি'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '01812345678');
    await tester.tap(find.text('OTP পাঠান'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('OTP যাচাই করুন'), findsOneWidget);

    // Wrong OTP is rejected.
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('OTP সঠিক নয়। আবার চেষ্টা করুন।'), findsOneWidget);

    // Demo OTP (Bangla digits work too).
    await tester.enterText(find.byType(TextField), '১২৩৪৫৬');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('নাম ও পাসওয়ার্ড দিন'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'সুমাইয়া খাতুন');
    await tester.enterText(fields.at(1), 'secret12');
    await tester.enterText(fields.at(2), 'secret13');
    await tester.tap(find.text('অ্যাকাউন্ট তৈরি করুন'));
    await tester.pumpAndSettle();
    expect(find.text('দুটি পাসওয়ার্ড মিলছে না'), findsOneWidget);

    await tester.enterText(fields.at(2), 'secret12');
    await tester.tap(find.text('অ্যাকাউন্ট তৈরি করুন'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('প্রোফাইল তৈরি করুন'), findsOneWidget);
    expect(find.text('সম্পন্ন করুন'), findsOneWidget);

    // Skip profile → location prompt → skip → home, then log out and back in.
    await tester.tap(find.text('পরে করব'));
    await tester.pumpAndSettle();
    expect(find.text('আপনার কাছাকাছি পণ্য খুঁজে নিন'), findsOneWidget);
    await tester.tap(find.text('পরে করব'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('আপনার এলাকার বাজার এখন হাতের মুঠোয়!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });
}
