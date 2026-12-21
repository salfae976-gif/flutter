enum NotificationType {
  like,
  comment,
  follow,
  mention,
  message,
}

class NotificationItem {
  final String id;
  final int? conversationId;
  final int senderId;
  final String senderName;
  final String senderUsername;
  final String? senderAvatar;
  final NotificationType type;
  final String message;
  final String? targetPostId;
  final String? targetPostImage;
  final DateTime createdAt;
  final bool isRead;

  NotificationItem({
    required this.id,
    this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderUsername,
    this.senderAvatar,
    required this.type,
    required this.message,
    this.targetPostId,
    this.targetPostImage,
    required this.createdAt,
    this.isRead = false,
  });
}
