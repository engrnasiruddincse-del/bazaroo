import 'dart:convert';

import 'package:bazaroo/app.dart';
import 'package:bazaroo/core/services/voice_service.dart';
import 'package:bazaroo/core/storage/local_storage.dart';
import 'package:bazaroo/core/widgets/app_image.dart';
import 'package:bazaroo/data/models/chat.dart';
import 'package:bazaroo/data/repositories/repository_providers.dart';
import 'package:bazaroo/features/chat/chat_controller.dart';
import 'package:bazaroo/features/chat/widgets/chat_composer.dart';
import 'package:bazaroo/features/community/community_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRecorder extends VoiceRecorder {
  int cancelled = 0;
  @override
  Future<void> start() async {}
  @override
  Stream<int> get levels => Stream.fromIterable([10, 80, 40]);
  @override
  Future<String?> stop() async => '/tmp/voice.m4a';
  @override
  Future<void> cancel() async => cancelled++;
}

void main() {
  late _FakeRecorder recorder;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    AppImage.networkEnabled = false;
  });

  Future<(GoRouter, ProviderContainer)> open(
      WidgetTester tester, String route) async {
    SharedPreferences.setMockInitialValues({
      LocalStorage.kOnboardingDone: true,
      LocalStorage.kLocationPromptSeen: true,
      LocalStorage.kUserProfile:
          '{"id":"u_me","name":"রাশেদ","phone":"01700000000","address":"","joinedAt":"2026-01-01T00:00:00.000"}',
    });
    FlutterSecureStorage.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    recorder = _FakeRecorder();
    await tester.binding.setSurfaceSize(const Size(400, 860));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        voiceRecorderProvider.overrideWith((ref) => recorder),
      ],
      child: const BazarooApp(),
    ));
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pump(const Duration(seconds: 1));
    final element = tester.element(find.byType(Scaffold).first);
    final container = ProviderScope.containerOf(element);
    final router = GoRouter.of(element)..go(route);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 600));
    }
    return (router, container);
  }

  testWidgets('voice: record, send, cancel, and the seller replies',
      (tester) async {
    final (_, c) = await open(tester, '/chat/c2');
    Conversation conv() => c
        .read(chatControllerProvider)
        .requireValue
        .firstWhere((x) => x.id == 'c2');
    final before = conv().messages.length;

    // The stopwatch runs on real time, so wait for real.
    await tester.tap(find.byTooltip('ভয়েস রেকর্ড করুন'));
    await tester.pump();
    await tester
        .runAsync(() => Future.delayed(const Duration(milliseconds: 1100)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('ভয়েস পাঠান'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(conv().messages.length, before + 1);
    expect(conv().lastMessage!.type, MessageType.voice);
    expect(conv().lastMessage!.mediaPath, '/tmp/voice.m4a');
    expect(conv().lastMessage!.seconds, greaterThanOrEqualTo(1));
    expect(conv().lastMessage!.wave, [10, 80, 40]);
    expect(find.byTooltip('ভয়েস শুনুন'), findsOneWidget);

    await tester.tap(find.byTooltip('ভয়েস রেকর্ড করুন'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byTooltip('বাতিল করুন'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(recorder.cancelled, 1);
    expect(conv().messages.length, before + 1);

    await tester.pump(const Duration(seconds: 3)); // demo reply
    expect(conv().messages.length, before + 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offer: typed in Bangla digits, sent as a price card',
      (tester) async {
    final (_, c) = await open(tester, '/chat/c2');
    await tester.tap(find.text('অফার করুন'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '০');
    await tester.tap(find.text('পাঠান'));
    await tester.pumpAndSettle();
    expect(find.text('সঠিক দাম লিখুন'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '২২');
    await tester.tap(find.text('পাঠান'));
    await tester.pump(const Duration(milliseconds: 500));
    final conv = c
        .read(chatControllerProvider)
        .requireValue
        .firstWhere((x) => x.id == 'c2');
    expect(conv.lastMessage!.amount, 22);
    expect(find.text('৳২২'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('profile from the feed: follow, tabs, message', (tester) async {
    final (_, c) = await open(tester, '/community');
    expect(find.byTooltip('মেসেজ'), findsWidgets);
    await tester.tap(find.text('রহিম মিয়া').first);
    await tester.pumpAndSettle();
    expect(find.text('১৩৭'), findsOneWidget);
    await tester.tap(find.text('ফলো করুন').first);
    await tester.pump();
    expect(find.text('১৩৮'), findsOneWidget);
    expect(c.read(followsControllerProvider), contains('s1'));
    for (final tab in ['ছবি', 'পণ্য', 'রিভিউ', 'পোস্ট']) {
      await tester.tap(find.text(tab).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
    await tester.tap(find.text('মেসেজ').first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(ChatComposer), findsOneWidget);
  });

  test('chats and posts saved by the previous version still load', () async {
    SharedPreferences.setMockInitialValues({
      LocalStorage.kChats: jsonEncode([
        {
          'id': 'c9', 'otherUserId': 's1', 'otherName': 'ক', 'otherAvatar': '',
          'productId': null, 'unreadCount': 0,
          'messages': [
            {'id': 'm', 'conversationId': 'c9', 'senderId': 's1', 'text': 'হ্যালো',
             'sentAt': '2026-12-01T00:00:00.000', 'type': 'text', 'productId': null}
          ],
        }
      ]),
      LocalStorage.kPosts: jsonEncode([
        {
          'id': 'w1', 'authorId': 's1', 'authorName': 'রহিম মিয়া', 'text': 'x',
          'type': 'advice', 'createdAt': '2026-12-01T00:00:00.000',
          'likes': 99, 'likedByMe': true,
          'comments': [
            {'id': 'a', 'authorName': 'খ', 'text': 'y',
             'createdAt': '2026-12-01T00:00:00.000'}
          ],
        }
      ]),
    });
    final c = ProviderContainer(overrides: [
      sharedPreferencesProvider
          .overrideWithValue(await SharedPreferences.getInstance())
    ]);
    addTearDown(c.dispose);
    final chats = await c.read(chatControllerProvider.future);
    expect(chats.single.lastMessage!.preview, 'হ্যালো');
    final posts = await c.read(communityControllerProvider.future);
    expect(posts.where((p) => p.id == 'w1').single.likes, 99);
    expect(posts.any((p) => p.id == 'w7'), isTrue);
  });

  test('long recordings are summarised to a fixed number of bars', () {
    expect(summariseLevels(List.generate(1000, (i) => i % 101)).length, 28);
    expect(summariseLevels([5, 6]), [5, 6]);
  });
}
