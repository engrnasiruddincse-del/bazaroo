enum MessageType { text, product, voice, image, offer, deal, location }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    this.type = MessageType.text,
    this.productId,
    this.mediaPath = '',
    this.seconds = 0,
    this.wave = const [],
    this.amount,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final MessageType type;
  final String? productId;

  /// Local file (or URL) of a voice message or photo.
  final String mediaPath;

  /// Voice length, and its recorded loudness as 0–100 bars.
  final int seconds;
  final List<int> wave;

  /// Price of an offer or a final deal.
  final double? amount;

  /// One-line summary for the conversation list.
  String get preview => switch (type) {
        MessageType.text => text,
        MessageType.product => '📦 পণ্য শেয়ার করা হয়েছে',
        MessageType.voice => '🎤 ভয়েস মেসেজ',
        MessageType.image => '📷 ছবি',
        MessageType.offer => '🏷️ দামের অফার',
        MessageType.deal => '🤝 ডিল ফাইনাল',
        MessageType.location => '📍 $text',
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'senderId': senderId,
        'text': text,
        'sentAt': sentAt.toIso8601String(),
        'type': type.name,
        'productId': productId,
        'mediaPath': mediaPath,
        'seconds': seconds,
        'wave': wave,
        'amount': amount,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] as String,
        conversationId: j['conversationId'] as String,
        senderId: j['senderId'] as String,
        text: j['text'] as String? ?? '',
        sentAt: DateTime.parse(j['sentAt'] as String),
        type: MessageType.values.byName(j['type'] as String? ?? 'text'),
        productId: j['productId'] as String?,
        mediaPath: j['mediaPath'] as String? ?? '',
        seconds: j['seconds'] as int? ?? 0,
        wave: (j['wave'] as List? ?? const []).cast<int>(),
        amount: (j['amount'] as num?)?.toDouble(),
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

  /// The product being discussed now: the latest one shared in the chat.
  String? get currentProductId =>
      messages.where((m) => m.productId != null).lastOrNull?.productId ??
      productId;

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
