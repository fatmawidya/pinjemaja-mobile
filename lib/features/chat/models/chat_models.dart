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
    required this.otherUsername,
    required this.itemName,
    required this.lastMessage,
    required this.lastActivityAt,
    required this.unreadCount,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id'] as int,
      otherUsername: json['other_username'] as String,
      itemName: json['item_name'] as String?,
      lastMessage: json['last_message'] as String?,
      lastActivityAt: DateTime.parse(json['last_activity_at'] as String),
      unreadCount: json['unread_count'] as int,
    );
  }

  final int id;
  final String otherUsername;
  final String? itemName;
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
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as int,
      senderId: json['sender'] as int,
      text: json['text'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      isDeleted: json['deleted_for_everyone'] as bool,
    );
  }

  final int id;
  final int senderId;
  final String text;
  final DateTime createdAt;
  final bool isDeleted;
}
