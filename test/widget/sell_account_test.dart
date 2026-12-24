import 'dart:convert';

import 'package:bazaroo/app_root.dart';
import 'package:bazaroo/core/services/image_picker_service.dart';
import 'package:bazaroo/core/services/speech_output.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/core/widgets/common.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/sell/new_product_screen.dart';
import 'package:bazaroo/features/sell/widgets/image_picker_grid.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Quiet extends SpeechOutput {
  @override
  Future<void> speak(String text, {bool interrupt = true}) async {}
  @override
  Future<void> stop() async {}
}

class _Picker extends ImagePickerService {
  _Picker(this.prefs);
  final SharedPreferences prefs;
  bool? pendingDuringPick;
  String? draftDuringPick;

  @override
  Future<String?> pickOne({bool camera = false, bool front = false}) async {
    pendingDuringPick = prefs.getBool(LocalStorage.kSellPhotoPending);
    draftDuringPick = prefs.getString(LocalStorage.kSellDraft);
    return '/new.jpg';
  }

  @override
  Future<List<String>> recoverLost() async => ['/lost.jpg'];
}

void main() {
  late SharedPreferences prefs;
  late _Picker picker;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 700));
    }
  }

  Future<void> start(WidgetTester tester,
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
    prefs = await SharedPreferences.getInstance();
    picker = _Picker(prefs);
    await tester.binding.setSurfaceSize(const Size(400, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(AppRoot(overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      speechOutputProvider.overrideWithValue(_Quiet()),
      imagePickerServiceProvider.overrideWithValue(picker),
    ]));
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await settle(tester);
  }

  void go(WidgetTester tester, String route) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);

  Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label);
  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;
  Map<String, dynamic> draft() =>
      jsonDecode(prefs.getString(LocalStorage.kSellDraft)!)
          as Map<String, dynamic>;

  testWidgets('typing a name fills in category, price and description',
      (tester) async {
    await start(tester);
    go(tester, '/add-product');
    await settle(tester);
    await tester.enterText(field('কী বিক্রি করবেন?'), 'টমেটো');
    await tester.pump();
    expect(find.text('শাকসবজি'), findsOneWidget);
    expect(find.textContaining('এমন পণ্যের দাম'), findsOneWidget);
    await tester.tap(find.textContaining('বসান'));
    await tester.tap(find.text('আজকের তাজা'));
    await tester.pump();
    expect(textOf(tester, 'প্রতি কেজি কত টাকা?'), isNotEmpty);
    expect(textOf(tester, 'পণ্যের বিবরণ'), contains('আজকের তাজা'));

    // The seller's own words are never overwritten.
    await tester.enterText(field('পণ্যের বিবরণ'), 'আমার লেখা');
    await tester.enterText(field('কী বিক্রি করবেন?'), 'লাল টমেটো');
    await tester.pump();
    expect(textOf(tester, 'পণ্যের বিবরণ'), 'আমার লেখা');

    // Leaving and coming back keeps everything.
    go(tester, '/home');
    await settle(tester);
    go(tester, '/add-product');
    await settle(tester);
    expect(textOf(tester, 'কী বিক্রি করবেন?'), 'লাল টমেটো');
    expect(textOf(tester, 'পণ্যের বিবরণ'), 'আমার লেখা');
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the draft is safe before the camera opens', (tester) async {
    await start(tester);
    go(tester, '/add-product');
    await settle(tester);
    await tester.enterText(field('কী বিক্রি করবেন?'), 'আলু');
    await tester.tap(find.text('ক্যামেরা'));
    await settle(tester);
    expect(picker.pendingDuringPick, isTrue);
    expect(picker.draftDuringPick, contains('আলু'));
    expect(prefs.getBool(LocalStorage.kSellPhotoPending), isFalse);
    expect(draft()['images'], ['/new.jpg']);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a photo lost with the app comes back after a restart',
      (tester) async {
    await start(tester, saved: {
      LocalStorage.kSellPhotoPending: true,
      LocalStorage.kSellDraft: '{"name":"আলু","images":["/a.jpg"]}',
    });
    expect(find.byType(NewProductScreen), findsOneWidget);
    expect(textOf(tester, 'কী বিক্রি করবেন?'), 'আলু');
    expect(tester.widget<ImagePickerGrid>(find.byType(ImagePickerGrid)).images,
        ['/a.jpg', '/lost.jpg']);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('changing the password needs the current one', (tester) async {
    await start(tester);
    go(tester, '/settings');
    await settle(tester);
    await tester.tap(find.text('পাসওয়ার্ড বদলান'));
    await settle(tester);
    Future<String?> change(String current) async {
      for (final (i, v) in [current, 'notun12', 'notun12'].indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), v);
      }
      await tester.tap(find.widgetWithText(AppButton, 'পাসওয়ার্ড বদলান'));
      await settle(tester);
      return const FlutterSecureStorage().read(key: 'pwd_01700000000');
    }

    expect(await change('000000'), isNull);
    await tester.pump(const Duration(seconds: 10));
    expect(await change('১২৩৪৫৬'), 'notun12');
    expect(find.text('সেটিংস'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('deleting the account needs the password and leaves nothing',
      (tester) async {
    await start(tester, saved: {
      LocalStorage.kCart: '{}',
      LocalStorage.kFavorites: ['p1'],
    });
    go(tester, '/delete-account');
    await settle(tester);
    Future<void> tryWith(String password) async {
      await tester.enterText(find.byType(TextFormField), password);
      await tester.tap(find.widgetWithText(AppButton, 'অ্যাকাউন্ট মুছে ফেলুন'));
      await settle(tester);
      await tester.tap(find.text('হ্যাঁ, মুছে ফেলুন'));
      await settle(tester);
    }

    await tryWith('000000');
    expect(prefs.containsKey(LocalStorage.kUserProfile), isTrue);
    await tester.pump(const Duration(seconds: 10));

    await tryWith('১২৩৪৫৬');
    // deleteAll() touches the real file system.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    await settle(tester);
    expect(prefs.containsKey(LocalStorage.kUserProfile), isFalse);
    expect(prefs.containsKey(LocalStorage.kFavorites), isFalse);
    expect(prefs.containsKey(LocalStorage.kSelectedLocation), isFalse);
    expect(find.text('অ্যাকাউন্ট ছাড়া ঘুরে দেখুন'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 10));
  });
}
