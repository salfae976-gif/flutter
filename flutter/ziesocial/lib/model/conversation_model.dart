class ConversationModel {
  final int id;
  final int otherUserId;
  final String otherUsername;
  final String otherName;
  final String? otherAvatar;
  final bool otherIsOnline;
  final String? otherLastSeen;
  final String? lastMessage;
  final int? lastMessageSenderId;
  final String? lastMessageTime;
  final int unreadCount;
  final String? updatedAt;

  ConversationModel({
    required this.id,
    required this.otherUserId,
    required this.otherUsername,
    required this.otherName,
    this.otherAvatar,
    this.otherIsOnline = false,
    this.otherLastSeen,
    this.lastMessage,
    this.lastMessageSenderId,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.updatedAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    final otherUser = json['other_user'] as Map<String, dynamic>? ?? {};
    return ConversationModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      otherUserId: otherUser['id'] is int
          ? otherUser['id']
          : int.parse(otherUser['id'].toString()),
      otherUsername: otherUser['username'] ?? '',
      otherName: otherUser['name'] ?? '',
      otherAvatar: otherUser['avatar'],
      otherIsOnline: otherUser['is_online'] == true ||
          otherUser['is_online'] == 1 ||
          otherUser['is_online'] == '1',
      otherLastSeen: otherUser['last_seen']?.toString(),
      lastMessage: json['last_message'],
      lastMessageSenderId: json['last_message_sender_id'] != null
          ? (json['last_message_sender_id'] is int
              ? json['last_message_sender_id']
              : int.tryParse(json['last_message_sender_id'].toString()))
          : null,
      lastMessageTime: json['last_message_time']?.toString(),
      unreadCount: json['unread_count'] is int
          ? json['unread_count']
          : int.tryParse(json['unread_count']?.toString() ?? '0') ?? 0,
      updatedAt: json['updated_at']?.toString(),
    );
  }

  ConversationModel copyWith({
    String? lastMessage,
    int? lastMessageSenderId,
    String? lastMessageTime,
    int? unreadCount,
    bool? otherIsOnline,
    String? otherLastSeen,
  }) {
    return ConversationModel(
      id: id,
      otherUserId: otherUserId,
      otherUsername: otherUsername,
      otherName: otherName,
      otherAvatar: otherAvatar,
      otherIsOnline: otherIsOnline ?? this.otherIsOnline,
      otherLastSeen: otherLastSeen ?? this.otherLastSeen,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageSenderId: lastMessageSenderId ?? this.lastMessageSenderId,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      updatedAt: lastMessageTime ?? updatedAt,
    );
  }
}

