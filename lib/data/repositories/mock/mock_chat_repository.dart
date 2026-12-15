import 'dart:async';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/local_storage.dart';
import '../../mock_data/mock_activity.dart';
import '../../models/chat.dart';
import '../interfaces/chat_repository.dart';

/// Local chat. Sends a canned auto-reply (clearly a demo) so the UI can show
/// incoming messages; a WebSocket repository would push real ones.
class MockChatRepository implements ChatRepository {
  MockChatRepository(this._storage);

  final LocalStorage _storage;
  final _incoming = StreamController<ChatMessage>.broadcast();

  static const _replies = [
    'জি, পণ্যটি এখনো আছে।',
    'ধন্যবাদ! আমি একটু পরে বিস্তারিত জানাচ্ছি।',
    'দাম কিছুটা কমানো যাবে, অর্ডার করে ফেলুন।',
    'আজকেই পাঠানো সম্ভব ইনশাআল্লাহ।',
  ];
  int _replyIndex = 0;

  @override
  Stream<ChatMessage> get incoming => _incoming.stream;

  List<Conversation> _load() {
    final raw = _storage.getJson(LocalStorage.kChats);
    if (raw is List) {
      return raw
          .map((e) => Conversation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    final seed = seedConversations();
    _save(seed);
    return seed;
  }

  Future<void> _save(List<Conversation> list) => _storage.setJson(
      LocalStorage.kChats, list.map((c) => c.toJson()).toList());

  @override
  Future<List<Conversation>> fetchConversations() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _load();
  }

  @override
  Future<Conversation> startConversation({
    required String otherUserId,
    required String otherName,
    required String otherAvatar,
    String? productId,
  }) async {
    final list = _load();
    final existing = list.where((c) => c.otherUserId == otherUserId);
    if (existing.isNotEmpty) return existing.first;
    final conv = Conversation(
      id: 'c${DateTime.now().millisecondsSinceEpoch}',
      otherUserId: otherUserId,
      otherName: otherName,
      otherAvatar: otherAvatar,
      productId: productId,
      messages: const [],
    );
    await _save([conv, ...list]);
    return conv;
  }

  @override
  Future<ChatMessage> sendMessage(ChatMessage message) async {
    final list = _load();
    final i = list.indexWhere((c) => c.id == message.conversationId);
    if (i >= 0) {
      list[i] = list[i].copyWith(messages: [...list[i].messages, message]);
      await _save(list);
      final reply = switch (message.type) {
        MessageType.product => null,
        MessageType.text => _replies[_replyIndex++ % _replies.length],
        MessageType.voice => 'ভয়েস মেসেজ পেয়েছি, একটু পরে শুনে জানাচ্ছি।',
        MessageType.image => 'ছবিটা দেখলাম, ধন্যবাদ।',
        MessageType.offer => 'আপনার অফারটা দেখলাম। এই দামে দেওয়া যাবে।',
        MessageType.deal => 'ডিল ঠিক আছে। ইনশাআল্লাহ সময়মতো পাবেন।',
        MessageType.location => 'ঠিকানা পেয়েছি, ধন্যবাদ।',
      };
      if (reply != null) _scheduleDemoReply(list[i], reply);
    }
    return message;
  }

  void _scheduleDemoReply(Conversation conv, String text) {
    Timer(const Duration(seconds: 2), () async {
      if (_incoming.isClosed) return;
      final reply = ChatMessage(
        id: 'm${DateTime.now().microsecondsSinceEpoch}',
        conversationId: conv.id,
        senderId: conv.otherUserId,
        text: text,
        sentAt: DateTime.now(),
      );
      final list = _load();
      final i = list.indexWhere((c) => c.id == conv.id);
      if (i < 0) return;
      list[i] = list[i].copyWith(messages: [...list[i].messages, reply]);
      await _save(list);
      _incoming.add(reply);
    });
  }

  @override
  Future<void> markRead(String conversationId) async {
    final list = _load();
    final i = list.indexWhere((c) => c.id == conversationId);
    if (i >= 0 && list[i].unreadCount > 0) {
      list[i] = list[i].copyWith(unreadCount: 0);
      await _save(list);
    }
  }

  @override
  void dispose() => _incoming.close();

  static String get me => AppConstants.currentUserId;
}
