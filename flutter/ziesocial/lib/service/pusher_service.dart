import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:pusher_channels_flutter/pusher_channels_flutter.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:http/http.dart' as http;

/// Service untuk mengelola koneksi Pusher Channels
class PusherService {
  static final PusherService _instance = PusherService._internal();
  factory PusherService() => _instance;
  PusherService._internal();

  PusherChannelsFlutter? _pusher;
  int? _currentUserId;
  bool _isConnected = false;

  // Callbacks
  Function(Map<String, dynamic>)? onNewMessage;
  Function(Map<String, dynamic>)? onMessagesRead;
  Function(Map<String, dynamic>)? onTyping;
  Function(Map<String, dynamic>)? onConversationUpdated;
  Function()? onConnectionEstablished;
  Function()? onConnectionError;

  bool get isConnected => _isConnected;

  // ======================================================
  // PENTING: Ganti dengan Pusher Key dan Cluster Anda!
  // ======================================================
  static const String _pusherKey = 'YOUR_PUSHER_KEY';
  static const String _pusherCluster = 'ap1';

  /// Inisialisasi dan koneksi ke Pusher
  Future<void> connect(int userId) async {
    if (_pusherKey.isEmpty || _pusherKey == 'YOUR_PUSHER_KEY') {
      debugPrint('PusherService: Pusher key belum dikonfigurasi. Menggunakan auto-sync realtime.');
      return;
    }

    if (_isConnected && _currentUserId == userId) return;

    _currentUserId = userId;

    try {
      _pusher = PusherChannelsFlutter.getInstance();

      await _pusher!.init(
        apiKey: _pusherKey,
        cluster: _pusherCluster,
        onConnectionStateChange: _onConnectionStateChange,
        onError: _onError,
        onSubscriptionSucceeded: _onSubscriptionSucceeded,
        onEvent: _onEvent,
        onAuthorizer: _onAuthorizer,
      );

      await _pusher!.connect();
      debugPrint('PusherService: Connecting...');
    } catch (e) {
      debugPrint('PusherService: Error initializing: $e');
    }
  }

  /// Disconnect dari Pusher
  Future<void> disconnect() async {
    if (_pusher == null) return;
    try {
      await _pusher?.disconnect();
      _isConnected = false;
      _currentUserId = null;
      debugPrint('PusherService: Disconnected');
    } catch (e) {
      debugPrint('PusherService: Error disconnecting: $e');
    }
  }

  /// Subscribe ke channel percakapan
  Future<void> subscribeToChat(int conversationId) async {
    if (!_isConnected || _pusher == null) return;
    final channelName = 'private-chat.$conversationId';
    try {
      await _pusher?.subscribe(channelName: channelName);
      debugPrint('PusherService: Subscribed to $channelName');
    } catch (e) {
      debugPrint('PusherService: Error subscribing to $channelName: $e');
    }
  }

  /// Unsubscribe dari channel percakapan
  Future<void> unsubscribeFromChat(int conversationId) async {
    if (!_isConnected || _pusher == null) return;
    final channelName = 'private-chat.$conversationId';
    try {
      await _pusher?.unsubscribe(channelName: channelName);
      debugPrint('PusherService: Unsubscribed from $channelName');
    } catch (e) {
      debugPrint('PusherService: Error unsubscribing from $channelName: $e');
    }
  }

  /// Subscribe ke channel personal user
  Future<void> subscribeToUser(int userId) async {
    if (!_isConnected || _pusher == null) return;
    final channelName = 'private-user.$userId';
    try {
      await _pusher?.subscribe(channelName: channelName);
      debugPrint('PusherService: Subscribed to $channelName');
    } catch (e) {
      debugPrint('PusherService: Error subscribing to $channelName: $e');
    }
  }

  // --- Private Handlers ---

  void _onConnectionStateChange(dynamic currentState, dynamic previousState) {
    debugPrint('PusherService: Connection state: $previousState -> $currentState');
    if (currentState == 'CONNECTED') {
      _isConnected = true;
      // Subscribe ke channel personal setelah terhubung
      if (_currentUserId != null) {
        subscribeToUser(_currentUserId!);
      }
      onConnectionEstablished?.call();
    } else if (currentState == 'DISCONNECTED') {
      _isConnected = false;
    }
  }

  void _onError(String message, int? code, dynamic e) {
    debugPrint('PusherService: Error: $message (code: $code)');
    onConnectionError?.call();
  }

  void _onSubscriptionSucceeded(String channelName, dynamic data) {
    debugPrint('PusherService: Subscription succeeded: $channelName');
  }

  void _onEvent(PusherEvent event) {
    debugPrint('PusherService: Event received: ${event.eventName} on ${event.channelName}');

    if (event.data == null) return;

    try {
      final data = jsonDecode(event.data!) as Map<String, dynamic>;

      switch (event.eventName) {
        case 'new-message':
          onNewMessage?.call(data);
          break;
        case 'messages-read':
          onMessagesRead?.call(data);
          break;
        case 'typing':
          onTyping?.call(data);
          break;
        case 'conversation-updated':
          onConversationUpdated?.call(data);
          break;
      }
    } catch (e) {
      debugPrint('PusherService: Error parsing event data: $e');
    }
  }

  /// Authorizer untuk private channels - memanggil backend
  Future<Map<String, String>> _onAuthorizer(
      String channelName, String socketId, dynamic options) async {
    debugPrint('PusherService: Authorizing $channelName for socket $socketId');
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.pusherAuth),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: jsonEncode({
          'socket_id': socketId,
          'channel_name': channelName,
          'user_id': _currentUserId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return {
          'auth': data['auth']?.toString() ?? '',
          'shared_secret': data['shared_secret']?.toString() ?? '',
        };
      } else {
        debugPrint('PusherService: Auth failed: ${response.statusCode} ${response.body}');
        return {};
      }
    } catch (e) {
      debugPrint('PusherService: Auth error: $e');
      return {};
    }
  }
}

