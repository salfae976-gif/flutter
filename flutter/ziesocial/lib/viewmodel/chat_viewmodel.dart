import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/chat_message_model.dart';
import 'package:ziesocial/model/conversation_model.dart';
import 'package:ziesocial/service/fcm_service.dart';
import 'package:ziesocial/service/pusher_service.dart';

class ChatViewModel extends ChangeNotifier {
  final ApiClient _apiClient;
  final PusherService _pusherService = PusherService();

  ChatViewModel(this._apiClient);

  // State
  List<ConversationModel> _conversations = [];
  List<ChatMessageModel> _messages = [];
  bool _isLoadingConversations = false;
  bool _isLoadingMessages = false;
  bool _isSending = false;
  bool _isRefreshingSilently = false;
  bool _hasInitializedConversations = false;
  bool _isSyncing = false;
  String? _error;
  int? _activeConversationId;
  bool _isOtherUserTyping = false;
  Timer? _typingTimer;
  Timer? _typingResetTimer;
  final Set<String> _notifiedMessageKeys = {};

  /// Callback notifikasi in-app saat ada pesan baru masuk
  void Function(ConversationModel conv)? onIncomingMessage;

  // Getters
  List<ConversationModel> get conversations => _conversations;
  List<ChatMessageModel> get messages => _messages;
  bool get isLoadingConversations => _isLoadingConversations;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isSending => _isSending;
  String? get error => _error;
  int? get activeConversationId => _activeConversationId;
  bool get isOtherUserTyping => _isOtherUserTyping;

  int get totalUnreadCount =>
      _conversations.fold(0, (sum, c) => sum + c.unreadCount);

  /// Inisialisasi Pusher dan setup event listeners
  void initializePusher(int userId) {
    _pusherService.onNewMessage = _handleNewMessage;
    _pusherService.onMessagesRead = _handleMessagesRead;
    _pusherService.onTyping = _handleTyping;
    _pusherService.onConversationUpdated = _handleConversationUpdated;
    _pusherService.onConnectionEstablished = () {
      debugPrint('ChatViewModel: Pusher connected');
      // Subscribe ke semua percakapan aktif
      for (final conv in _conversations) {
        _pusherService.subscribeToChat(conv.id);
      }
    };

    _pusherService.connect(userId);
  }

  /// Ambil daftar percakapan
  Future<void> fetchConversations(int userId) async {
    _isLoadingConversations = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(
        '${ApiConstants.listConversations}?user_id=$userId',
      );
      final List data = response['data'] ?? [];
      _conversations = data.map((json) => ConversationModel.fromJson(json)).toList();
      _hasInitializedConversations = true;

      // Jika saat pertama masuk ada pesan belum dibaca dari orang lain, tampilkan notifikasi
      for (final conv in _conversations) {
        if (conv.unreadCount > 0 &&
            conv.lastMessage != null &&
            conv.lastMessage!.isNotEmpty &&
            conv.lastMessageSenderId != null &&
            conv.lastMessageSenderId != userId &&
            _activeConversationId != conv.id) {
          final key = '${conv.id}_${conv.lastMessageTime}_${conv.lastMessage}';
          if (!_notifiedMessageKeys.contains(key)) {
            _notifiedMessageKeys.add(key);
            FCMService().showMessageNotification(
              conversationId: conv.id,
              senderId: conv.otherUserId,
              senderName: conv.otherName,
              message: conv.lastMessage!,
            );
            onIncomingMessage?.call(conv);
            break; // Tampilkan notifikasi pesan terbaru terlebih dahulu
          }
        }
      }

      // Subscribe ke semua channel percakapan
      for (final conv in _conversations) {
        _pusherService.subscribeToChat(conv.id);
      }
    } catch (e) {
      _error = e.toString();
      debugPrint('ChatViewModel: Error fetching conversations: $e');
    }

    _isLoadingConversations = false;
    notifyListeners();
  }

  /// Refresh percakapan di background tanpa menampilkan spinner (untuk polling realtime & notifikasi)
  Future<void> refreshConversationsSilently(int userId) async {
    if (_isRefreshingSilently) return;
    _isRefreshingSilently = true;

    try {
      final response = await _apiClient.get(
        '${ApiConstants.listConversations}?user_id=$userId',
      );
      final List data = response['data'] ?? [];
      final newConversations =
          data.map((json) => ConversationModel.fromJson(json)).toList();

      // Cek apakah ada pesan baru yang masuk untuk memicu notifikasi HP
      for (final newConv in newConversations) {
        final oldConv = _conversations.firstWhere(
          (c) => c.id == newConv.id,
          orElse: () => ConversationModel(
            id: -1,
            otherUserId: -1,
            otherUsername: '',
            otherName: '',
            unreadCount: 0,
          ),
        );

        // Notifikasi muncul jika:
        // 1. Daftar percakapan awal sudah pernah dimuat
        // 2. Percakapan baru dengan pesan belum dibaca ATAU unreadCount bertambah ATAU pesan terakhir berubah
        // 3. Pesan BUKAN dari user sendiri
        // 4. User sedang TIDAK membuka ruang obrolan tersebut
        final bool isNewConversationMsg =
            oldConv.id == -1 && newConv.unreadCount > 0;
        final bool isUpdatedConversationMsg = oldConv.id != -1 &&
            (newConv.unreadCount > oldConv.unreadCount ||
                (newConv.lastMessageTime != null &&
                    newConv.lastMessageTime != oldConv.lastMessageTime));

        final bool isNewMessage = _hasInitializedConversations &&
            (isNewConversationMsg || isUpdatedConversationMsg) &&
            newConv.lastMessage != null &&
            newConv.lastMessage!.isNotEmpty &&
            newConv.lastMessageSenderId != null &&
            newConv.lastMessageSenderId != userId &&
            _activeConversationId != newConv.id;

        if (isNewMessage) {
          final key =
              '${newConv.id}_${newConv.lastMessageTime}_${newConv.lastMessage}';
          if (!_notifiedMessageKeys.contains(key)) {
            _notifiedMessageKeys.add(key);
            debugPrint(
                'ChatViewModel: Pesan baru terdeteksi dari ${newConv.otherName}: ${newConv.lastMessage}');
            FCMService().showMessageNotification(
              conversationId: newConv.id,
              senderId: newConv.otherUserId,
              senderName: newConv.otherName,
              message: newConv.lastMessage!,
            );
            onIncomingMessage?.call(newConv);
          }
        }
      }

      _hasInitializedConversations = true;

      bool hasChanged = newConversations.length != _conversations.length;
      if (!hasChanged) {
        for (int i = 0; i < newConversations.length; i++) {
          if (newConversations[i].lastMessage != _conversations[i].lastMessage ||
              newConversations[i].unreadCount != _conversations[i].unreadCount ||
              newConversations[i].id != _conversations[i].id) {
            hasChanged = true;
            break;
          }
        }
      }

      if (hasChanged) {
        _conversations = newConversations;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('ChatViewModel: Silent refresh error: $e');
    } finally {
      _isRefreshingSilently = false;
    }
  }

  /// Buat atau ambil percakapan dengan user lain
  Future<int?> getOrCreateConversation(int userId, int otherUserId) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.getOrCreateConversation,
        body: {
          'user_id': userId,
          'other_user_id': otherUserId,
        },
      );

      final conv = response['conversation'];
      if (conv != null) {
        final conversationId = conv['id'] is int ? conv['id'] : int.parse(conv['id'].toString());

        // Subscribe ke channel percakapan
        _pusherService.subscribeToChat(conversationId);

        return conversationId;
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ChatViewModel: Error creating conversation: $e');
    }
    return null;
  }

  /// Ambil riwayat pesan percakapan
  Future<void> fetchMessages(int conversationId, int userId) async {
    _isLoadingMessages = true;
    _activeConversationId = conversationId;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(
        '${ApiConstants.chatMessages}?conversation_id=$conversationId&user_id=$userId',
      );
      final List data = response['data'] ?? [];
      _messages = data.map((json) => ChatMessageModel.fromJson(json)).toList();

      // Subscribe ke channel percakapan ini
      _pusherService.subscribeToChat(conversationId);

      // Mark messages as read
      markAsRead(conversationId, userId);
    } catch (e) {
      _error = e.toString();
      debugPrint('ChatViewModel: Error fetching messages: $e');
    }

    _isLoadingMessages = false;
    notifyListeners();
  }

  /// Kirim pesan baru (dengan optimistic UI)
  Future<void> sendMessage({
    required int conversationId,
    required int senderId,
    required String message,
  }) async {
    if (message.trim().isEmpty) return;

    // Generate client_temp_id unik
    final clientTempId = 'temp_${DateTime.now().millisecondsSinceEpoch}_$senderId';

    // 1. Optimistic UI: tambah pesan lokal dengan status 'sent'
    final optimisticMessage = ChatMessageModel(
      conversationId: conversationId,
      senderId: senderId,
      message: message.trim(),
      status: 'sent',
      clientTempId: clientTempId,
      createdAt: DateTime.now().toIso8601String(),
    );
    _messages.add(optimisticMessage);
    notifyListeners();

    _isSending = true;

    try {
      final response = await _apiClient.post(
        ApiConstants.sendMessage,
        body: {
          'conversation_id': conversationId,
          'sender_id': senderId,
          'message': message.trim(),
          'client_temp_id': clientTempId,
        },
      );

      final data = response['data'];
      if (data != null) {
        final serverMessage = ChatMessageModel.fromJson(data);

        // 2. Ganti pesan optimistic dengan pesan dari server (berdasarkan client_temp_id)
        final index = _messages.indexWhere((m) => m.clientTempId == clientTempId);
        if (index >= 0) {
          _messages[index] = serverMessage;
        }

        // Update conversation list
        _updateConversationLastMessage(conversationId, message.trim(), senderId);
      }
    } catch (e) {
      // Mark optimistic message as failed
      final index = _messages.indexWhere((m) => m.clientTempId == clientTempId);
      if (index >= 0) {
        _messages[index] = _messages[index].copyWith(status: 'failed');
      }
      _error = e.toString();
      debugPrint('ChatViewModel: Error sending message: $e');
    }

    _isSending = false;
    notifyListeners();
  }

  /// Mark semua pesan sebagai read
  Future<void> markAsRead(int conversationId, int userId) async {
    try {
      await _apiClient.post(
        ApiConstants.markAsRead,
        body: {
          'conversation_id': conversationId,
          'user_id': userId,
        },
      );

      // Update unread count di conversation list
      final index = _conversations.indexWhere((c) => c.id == conversationId);
      if (index >= 0) {
        _conversations[index] = _conversations[index].copyWith(unreadCount: 0);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('ChatViewModel: Error marking as read: $e');
    }
  }

  /// Kirim typing indicator
  void sendTypingIndicator(int conversationId, int userId, bool isTyping) {
    // Debounce: kirim max 1x per 2 detik
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(milliseconds: 300), () {
      _apiClient.post(
        ApiConstants.chatTyping,
        body: {
          'conversation_id': conversationId,
          'user_id': userId,
          'is_typing': isTyping,
        },
      ).catchError((e) {
        debugPrint('ChatViewModel: Error sending typing: $e');
      });
    });
  }

  /// Sinkronisasi pesan realtime (otomatis & background)
  Future<bool> syncMessages(int conversationId, int userId) async {
    if (_activeConversationId != conversationId) return false;
    if (_isSyncing) return false;
    _isSyncing = true;

    try {
      if (_messages.isEmpty) {
        await fetchMessages(conversationId, userId);
        return _messages.isNotEmpty;
      }

      // Ambil pesan terakhir yang ada di list
      final lastId = _messages
          .where((m) => m.id != null)
          .fold<int>(0, (max, m) => m.id! > max ? m.id! : max);

      final response = await _apiClient.get(
        '${ApiConstants.chatMessages}?conversation_id=$conversationId&user_id=$userId&after_id=$lastId',
      );
      final List data = response['data'] ?? [];
      bool hasNewMessages = false;

      for (final json in data) {
        final msg = ChatMessageModel.fromJson(json);
        // Deduplikasi: cek ID dan client_temp_id
        if (!_messages.any((m) =>
            (m.id != null && m.id == msg.id) ||
            (m.clientTempId != null &&
                msg.clientTempId != null &&
                m.clientTempId == msg.clientTempId))) {
          _messages.add(msg);
          hasNewMessages = true;
        }
      }

      // Sync status pesan yang sudah dibaca lawan bicara
      final lastReadId = response['last_read_message_id'] is int
          ? response['last_read_message_id'] as int
          : int.tryParse(response['last_read_message_id']?.toString() ?? '') ?? 0;

      bool readStatusUpdated = false;
      if (lastReadId > 0) {
        for (int i = 0; i < _messages.length; i++) {
          if (_messages[i].senderId == userId &&
              _messages[i].id != null &&
              _messages[i].id! <= lastReadId &&
              _messages[i].status != 'read') {
            _messages[i] = _messages[i].copyWith(status: 'read');
            readStatusUpdated = true;
          }
        }
      }

      if (hasNewMessages || readStatusUpdated) {
        notifyListeners();
      }

      if (hasNewMessages) {
        // Tandai pesan baru dari lawan sebagai read
        markAsRead(conversationId, userId);
      }

      return hasNewMessages;
    } catch (e) {
      debugPrint('ChatViewModel: Error syncing messages: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Keluar dari chat room
  void leaveChat() {
    _activeConversationId = null;
    _messages.clear();
    _isOtherUserTyping = false;
    _typingResetTimer?.cancel();
    notifyListeners();
  }

  /// Cleanup
  void disposePusher() {
    _pusherService.disconnect();
    _typingTimer?.cancel();
    _typingResetTimer?.cancel();
  }

  // --- Pusher Event Handlers ---

  void _handleNewMessage(Map<String, dynamic> data) {
    final msg = ChatMessageModel.fromJson(data);

    // Notifikasi jika pesan bukan dari user sendiri dan room chat sedang tidak aktif dibuka
    if (msg.conversationId != _activeConversationId) {
      final conv = _conversations.firstWhere(
        (c) => c.id == msg.conversationId,
        orElse: () => ConversationModel(
          id: msg.conversationId,
          otherUserId: msg.senderId,
          otherUsername: '',
          otherName: 'Pesan Baru',
        ),
      );

      FCMService().showMessageNotification(
        conversationId: msg.conversationId,
        senderId: msg.senderId,
        senderName:
            conv.otherName.isNotEmpty ? conv.otherName : 'ZieSocial Chat',
        message: msg.message,
      );
    }

    // Deduplikasi: cek ID dan client_temp_id
    final alreadyExists = _messages.any((m) =>
        (m.id != null && m.id == msg.id) ||
        (m.clientTempId != null &&
            msg.clientTempId != null &&
            m.clientTempId == msg.clientTempId));

    if (!alreadyExists && msg.conversationId == _activeConversationId) {
      _messages.add(msg);
      notifyListeners();
    }

    // Update conversation list
    _updateConversationLastMessage(
      msg.conversationId,
      msg.message,
      msg.senderId,
      incrementUnread: msg.conversationId != _activeConversationId,
    );
  }

  void _handleMessagesRead(Map<String, dynamic> data) {
    final conversationId = data['conversation_id'] is int
        ? data['conversation_id']
        : int.tryParse(data['conversation_id']?.toString() ?? '');

    if (conversationId == _activeConversationId) {
      // Update semua pesan menjadi 'read'
      for (int i = 0; i < _messages.length; i++) {
        if (_messages[i].status != 'read') {
          _messages[i] = _messages[i].copyWith(
            status: 'read',
            readAt: data['read_at']?.toString(),
          );
        }
      }
      notifyListeners();
    }
  }

  void _handleTyping(Map<String, dynamic> data) {
    final conversationId = data['conversation_id'] is int
        ? data['conversation_id']
        : int.tryParse(data['conversation_id']?.toString() ?? '');
    final isTyping = data['is_typing'] == true;

    if (conversationId == _activeConversationId) {
      _isOtherUserTyping = isTyping;
      notifyListeners();

      // Auto-reset typing setelah 5 detik (jika tidak ada update)
      _typingResetTimer?.cancel();
      if (isTyping) {
        _typingResetTimer = Timer(const Duration(seconds: 5), () {
          _isOtherUserTyping = false;
          notifyListeners();
        });
      }
    }
  }

  void _handleConversationUpdated(Map<String, dynamic> data) {
    final conversationId = data['conversation_id'] is int
        ? data['conversation_id']
        : int.tryParse(data['conversation_id']?.toString() ?? '');

    if (conversationId != null) {
      _updateConversationLastMessage(
        conversationId,
        data['last_message']?.toString() ?? '',
        data['sender_id'] is int
            ? data['sender_id']
            : int.tryParse(data['sender_id']?.toString() ?? '') ?? 0,
        incrementUnread: conversationId != _activeConversationId,
      );
    }
  }

  void _updateConversationLastMessage(
    int conversationId,
    String message,
    int senderId, {
    bool incrementUnread = false,
  }) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index >= 0) {
      _conversations[index] = _conversations[index].copyWith(
        lastMessage: message,
        lastMessageSenderId: senderId,
        lastMessageTime: DateTime.now().toIso8601String(),
        unreadCount: incrementUnread
            ? _conversations[index].unreadCount + 1
            : _conversations[index].unreadCount,
      );

      // Pindahkan percakapan ke atas
      final conv = _conversations.removeAt(index);
      _conversations.insert(0, conv);

      notifyListeners();
    }
  }
}

