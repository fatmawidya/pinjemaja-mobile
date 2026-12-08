const chatMessageLimit = 2000;

String? validateChatMessage(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Tulis pesan terlebih dahulu.';
  if (text.runes.length > chatMessageLimit) {
    return 'Pesan maksimal $chatMessageLimit karakter.';
  }
  return null;
}

class ChatConversation {
  const ChatConversation({
    required this.id,
    this.otherUserId,
    this.contextItem,
    required this.otherUsername,
    required this.lastMessage,
    required this.lastActivityAt,
    required this.unreadCount,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id'] as int,
      otherUserId: json['other_user_id'] as int?,
      contextItem: ChatItem.fromJson(json['context_item']),
      otherUsername: json['other_username'] as String,
      lastMessage: json['last_message'] as String?,
      lastActivityAt: DateTime.parse(json['last_activity_at'] as String),
      unreadCount: json['unread_count'] as int,
    );
  }

  final int id;
  final int? otherUserId;
  final ChatItem? contextItem;
  final String otherUsername;
  final String? lastMessage;
  final DateTime lastActivityAt;
  final int unreadCount;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
    required this.isDeleted,
    this.editedAt,
    this.contextItem,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as int,
      senderId: json['sender'] as int,
      text: json['text'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      isDeleted: json['deleted_for_everyone'] as bool,
      editedAt: DateTime.tryParse(json['edited_at'] as String? ?? ''),
      contextItem: ChatItem.fromJson(json['context_item']),
    );
  }

  final int id;
  final int senderId;
  final String text;
  final DateTime createdAt;
  final bool isDeleted;
  final DateTime? editedAt;
  final ChatItem? contextItem;
}

class ChatItem {
  const ChatItem({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.price,
  });
  static ChatItem? fromJson(dynamic value) {
    if (value is! Map || value['id'] == null) return null;
    return ChatItem(
      id: value['id'].toString(),
      name: value['name'] as String,
      imageUrl: value['image_url'] as String?,
      price: (value['price'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final String? imageUrl;
  final int price;
}
