class ChatMessageModel {
  final int? id;
  final int conversationId;
  final int senderId;
  final String message;
  final String status; // 'sent', 'delivered', 'read'
  final String? clientTempId;
  final String? createdAt;
  final String? readAt;

  ChatMessageModel({
    this.id,
    required this.conversationId,
    required this.senderId,
    required this.message,
    this.status = 'sent',
    this.clientTempId,
    this.createdAt,
    this.readAt,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id']?.toString() ?? ''),
      conversationId: json['conversation_id'] is int
          ? json['conversation_id']
          : int.parse(json['conversation_id'].toString()),
      senderId: json['sender_id'] is int
          ? json['sender_id']
          : int.parse(json['sender_id'].toString()),
      message: json['message'] ?? '',
      status: json['status'] ?? 'sent',
      clientTempId: json['client_temp_id'],
      createdAt: json['created_at']?.toString(),
      readAt: json['read_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'message': message,
      'status': status,
      'client_temp_id': clientTempId,
      'created_at': createdAt,
      'read_at': readAt,
    };
  }

  ChatMessageModel copyWith({
    int? id,
    String? status,
    String? readAt,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      conversationId: conversationId,
      senderId: senderId,
      message: message,
      status: status ?? this.status,
      clientTempId: clientTempId,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }
}

