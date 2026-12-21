import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:ziesocial/core/contants.dart';

/// Handler untuk pesan FCM di background (harus top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('FCMService: Background message: ${message.messageId}');
}

/// Service untuk mengelola Firebase Cloud Messaging
class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  FirebaseMessaging? _messaging;
  FlutterLocalNotificationsPlugin? _localNotifications;

  int? _currentUserId;
  bool _isConfigured = false;

  bool get isConfigured => _isConfigured;

  // Callback ketika user menekan notifikasi
  Function(int conversationId, int senderId)? onNotificationTap;

  /// Inisialisasi notifikasi lokal & FCM secara aman
  Future<void> initialize(int userId) async {
    _currentUserId = userId;

    // 1. Setup local notifications SELALU diinisialisasi
    try {
      _localNotifications = FlutterLocalNotificationsPlugin();

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);

      await _localNotifications!.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      final androidPlatform = _localNotifications!
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      // Minta izin notifikasi di Android 13+
      await androidPlatform?.requestNotificationsPermission();

      // Buat notification channel dengan prioritas tertinggi (MAX) untuk notifikasi mengambang (heads-up / banner)
      final channel = AndroidNotificationChannel(
        'chat_messages_floating',
        'Pesan Masuk (Pop-up)',
        description: 'Notifikasi mengambang pop-up pesan baru',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 250, 250, 250]),
        showBadge: true,
      );

      await androidPlatform?.createNotificationChannel(channel);
      debugPrint('FCMService: Floating notification channel siap.');
    } catch (e) {
      debugPrint('FCMService: Local notification setup error: $e');
    }

    // 2. Setup Firebase jika file google-services.json sudah dikonfigurasi
    if (Firebase.apps.isEmpty) {
      debugPrint(
          'FCMService: Firebase belum aktif. Notifikasi lokal & chat realtime tetap berjalan aktif.');
      return;
    }

    try {
      _messaging = FirebaseMessaging.instance;

      // Request permission FCM
      final settings = await _messaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      debugPrint('FCMService: Permission status: ${settings.authorizationStatus}');

      // Dapatkan FCM token dan kirim ke server
      final token = await _messaging!.getToken();
      if (token != null) {
        debugPrint('FCMService: Token: $token');
        await _updateTokenOnServer(token);
      }

      // Listen token refresh
      _messaging!.onTokenRefresh.listen((newToken) {
        debugPrint('FCMService: Token refreshed');
        _updateTokenOnServer(newToken);
      });

      // Setup foreground message handler
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Setup notification tap handler (dari background/terminated)
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

      // Cek apakah app dibuka dari notifikasi (terminated state)
      final initialMessage = await _messaging!.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageOpenedApp(initialMessage);
      }

      _isConfigured = true;
    } catch (e) {
      debugPrint('FCMService initialization error: $e');
    }
  }

  /// Menampilkan notifikasi lokal untuk pesan baru (dengan suara & getar)
  Future<void> showMessageNotification({
    required int conversationId,
    required int senderId,
    required String senderName,
    required String message,
  }) async {
    try {
      if (_localNotifications == null) {
        _localNotifications = FlutterLocalNotificationsPlugin();
        const androidSettings =
            AndroidInitializationSettings('@mipmap/ic_launcher');
        const initSettings = InitializationSettings(android: androidSettings);
        await _localNotifications!.initialize(
          initSettings,
          onDidReceiveNotificationResponse: _onNotificationTap,
        );
      }

      debugPrint(
          'FCMService: Menampilkan notifikasi lokal -> $senderName: $message (Conv: $conversationId)');

      final androidDetails = AndroidNotificationDetails(
        'chat_messages_floating',
        'Pesan Masuk (Pop-up)',
        channelDescription: 'Notifikasi mengambang pop-up pesan baru',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 250, 250, 250]),
        category: AndroidNotificationCategory.message,
        visibility: NotificationVisibility.public,
        icon: '@mipmap/ic_launcher',
        ticker: '$senderName: $message',
        styleInformation: BigTextStyleInformation(
          message,
          contentTitle: senderName.isNotEmpty ? senderName : 'Pesan Baru',
          summaryText: 'ZieSocial Chat',
        ),
      );

      final notificationDetails = NotificationDetails(android: androidDetails);

      await _localNotifications!.show(
        (conversationId.hashCode ^ senderId.hashCode).abs(),
        senderName.isNotEmpty ? senderName : 'Pesan Baru',
        message,
        notificationDetails,
        payload: jsonEncode({
          'conversation_id': conversationId,
          'sender_id': senderId,
        }),
      );
    } catch (e) {
      debugPrint('FCMService: Error showing message notification: $e');
    }
  }

  /// Update FCM token di server
  Future<void> _updateTokenOnServer(String token) async {
    if (_currentUserId == null) return;
    try {
      await http.post(
        Uri.parse(ApiConstants.updateFcmToken),
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: jsonEncode({
          'user_id': _currentUserId,
          'fcm_token': token,
        }),
      );
      debugPrint('FCMService: Token updated on server');
    } catch (e) {
      debugPrint('FCMService: Error updating token: $e');
    }
  }

  /// Handle pesan yang diterima di foreground
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FCMService: Foreground message: ${message.messageId}');

    final notification = message.notification;
    if (notification == null || _localNotifications == null) return;

    // Tampilkan local notification
    _localNotifications!.show(
      message.hashCode,
      notification.title ?? 'Pesan Baru',
      notification.body ?? '',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'chat_messages',
          'Pesan Chat',
          channelDescription: 'Notifikasi pesan chat baru',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  /// Handle ketika user tap notifikasi (app dari background)
  void _handleMessageOpenedApp(RemoteMessage message) {
    debugPrint('FCMService: Notification opened: ${message.data}');
    _navigateFromData(message.data);
  }

  /// Handle ketika user tap local notification (foreground)
  void _onNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!) as Map<String, dynamic>;
        _navigateFromData(data);
      } catch (e) {
        debugPrint('FCMService: Error parsing notification payload: $e');
      }
    }
  }

  /// Navigate ke chat room berdasarkan data notifikasi
  void _navigateFromData(Map<String, dynamic> data) {
    final conversationId = int.tryParse(data['conversation_id']?.toString() ?? '');
    final senderId = int.tryParse(data['sender_id']?.toString() ?? '');

    if (conversationId != null && senderId != null) {
      onNotificationTap?.call(conversationId, senderId);
    }
  }

  /// Cleanup
  void dispose() {
    _currentUserId = null;
  }
}
