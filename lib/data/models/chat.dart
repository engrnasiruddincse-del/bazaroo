enum MessageType { text, product }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.type = MessageType.text,
    this.productId,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final MessageType type;
  final String? productId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'senderId': senderId,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
        'type': type.name,
        'productId': productId,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String,
        senderId: j['senderId'] as String,
        text: j['text'] as String? ?? '',
        sentAt: DateTime.parse(j['sentAt'] as String),
        type: MessageType.values.byName(j['type'] as String? ?? 'text'),
        productId: j['productId'] as String?,
      );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.otherUserId,
    required this.otherName,
    required this.otherAvatar,
    required this.messages,
    this.productId,
    this.unreadCount = 0,
  });

  final String id;
  final String otherUserId;
  final String otherName;
  final String otherAvatar;
  final String? productId;
  final List<ChatMessage> messages;
  final int unreadCount;

  ChatMessage? get lastMessage => messages.isEmpty ? null : messages.last;
  DateTime get lastActivity =>
      lastMessage?.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  Conversation copyWith({List<ChatMessage>? messages, int? unreadCount}) =>
      Conversation(
        id: id,
        otherUserId: otherUserId,
        otherName: otherName,
        otherAvatar: otherAvatar,
        productId: productId,
        messages: messages ?? this.messages,
        unreadCount: unreadCount ?? this.unreadCount,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'otherUserId': otherUserId,
        'otherName': otherName,
        'otherAvatar': otherAvatar,
        'productId': productId,
        'messages': messages.map((m) => m.toJson()).toList(),
        'unreadCount': unreadCount,
      };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'] as String,
        otherUserId: j['otherUserId'] as String,
        otherName: j['otherName'] as String,
        otherAvatar: j['otherAvatar'] as String? ?? '',
        productId: j['productId'] as String?,
        messages: (j['messages'] as List)
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        unreadCount: j['unreadCount'] as int? ?? 0,
      );
}
