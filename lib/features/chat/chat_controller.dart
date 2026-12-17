import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage.dart';
import '../../data/models/chat.dart';
import '../../data/repositories/interfaces/chat_repository.dart';
import '../../data/repositories/repository_providers.dart';
import '../authentication/auth_controller.dart';

class ChatController extends AsyncNotifier<List<Conversation>> {
  ChatRepository get _repo => ref.read(chatRepositoryProvider);

  /// Conversation currently on screen – incoming messages there are not
  /// counted as unread.
  String? openConversationId;

  @override
  Future<List<Conversation>> build() async {
    final sub = _repo.incoming.listen(_onIncoming);
    ref.onDispose(sub.cancel);
    return _repo.fetchConversations();
  }

  List<Conversation> get _current => state.asData?.value ?? const [];

  void _onIncoming(ChatMessage m) {
    final from =
        _current.where((c) => c.id == m.conversationId).firstOrNull?.otherUserId;
    if (ref.read(blockedPeopleProvider).contains(from)) return;
    final isOpen = openConversationId == m.conversationId;
    state = AsyncData([
      for (final c in _current)
        if (c.id == m.conversationId)
          c.copyWith(
            messages: [...c.messages, m],
            unreadCount: isOpen ? 0 : c.unreadCount + 1,
          )
        else
          c,
    ]);
    if (isOpen) _repo.markRead(m.conversationId);
  }

  Future<Conversation> start({
    required String otherUserId,
    required String otherName,
    required String otherAvatar,
    String? productId,
  }) async {
    final conv = await _repo.startConversation(
      otherUserId: otherUserId,
      otherName: otherName,
      otherAvatar: otherAvatar,
      productId: productId,
    );
    if (!_current.any((c) => c.id == conv.id)) {
      state = AsyncData([conv, ..._current]);
    }
    // Share the product card when starting a product-specific chat.
    if (productId != null &&
        !conv.messages.any((m) => m.productId == productId)) {
      await send(conv.id, '',
          type: MessageType.product, productId: productId);
    }
    return conv;
  }

  Future<void> send(
    String conversationId,
    String text, {
    MessageType type = MessageType.text,
    String? productId,
    String mediaPath = '',
    int seconds = 0,
    List<int> wave = const [],
    double? amount,
  }) async {
    final msg = ChatMessage(
      id: 'm${DateTime.now().microsecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: AppConstants.currentUserId,
      text: text.trim(),
      sentAt: DateTime.now(),
      type: type,
      productId: productId,
      mediaPath: mediaPath,
      seconds: seconds,
      wave: wave,
      amount: amount,
    );
    state = AsyncData([
      for (final c in _current)
        if (c.id == conversationId)
          c.copyWith(messages: [...c.messages, msg])
        else
          c,
    ]);
    await _repo.sendMessage(msg);
  }

  Future<void> markRead(String conversationId) async {
    state = AsyncData([
      for (final c in _current)
        c.id == conversationId ? c.copyWith(unreadCount: 0) : c,
    ]);
    await _repo.markRead(conversationId);
  }
}

final chatControllerProvider =
    AsyncNotifierProvider<ChatController, List<Conversation>>(
        ChatController.new);

/// People whose messages the user no longer wants.
class BlockedPeople extends Notifier<Set<String>> {
  @override
  Set<String> build() => ref
      .watch(localStorageProvider)
      .getStringList(LocalStorage.kBlockedPeople)
      .toSet();

  Future<void> set(String userId, {required bool blocked}) async {
    state = blocked ? {...state, userId} : ({...state}..remove(userId));
    await ref
        .read(localStorageProvider)
        .setStringList(LocalStorage.kBlockedPeople, state.toList());
  }
}

final blockedPeopleProvider =
    NotifierProvider<BlockedPeople, Set<String>>(BlockedPeople.new);

final unreadChatCountProvider = Provider<int>((ref) {
  if (!ref.watch(signedInProvider)) return 0;
  final list = ref.watch(chatControllerProvider).asData?.value ?? [];
  return list.fold(0, (sum, c) => sum + c.unreadCount);
});
