import '../../models/chat.dart';

/// Messaging contract. The mock keeps everything local; a WebSocket
/// implementation can push server messages through [incoming].
abstract class ChatRepository {
  Stream<ChatMessage> get incoming;
  Future<List<Conversation>> fetchConversations();
  Future<Conversation> startConversation({
    required String otherUserId,
    required String otherName,
    required String otherAvatar,
    String? productId,
  });
  Future<ChatMessage> sendMessage(ChatMessage message);
  Future<void> markRead(String conversationId);
  void dispose();
}
