import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  // Base URL cerdas:
  // - Web / Chrome: langsung pakai 'http://localhost' (cepat, tanpa batasan CORS / Ngrok)
  // - HP Fisik: pakai URL ngrok online
  static String get _host {
    if (kIsWeb) return 'http://localhost';
    return 'https://unchain-sleep-moonrise.ngrok-free.dev';
  }

  // Folder project di XAMPP berada di C:\xampp\htdocs\ziesocial\ziesocial
  static String get baseUrl => '$_host/ziesocial';

  // Auth
  static String get login => '$baseUrl/ziesocial/api/auth/login.php';
  static String get register => '$baseUrl/ziesocial/api/auth/register.php';

  // Posts
  static String get createPost => '$baseUrl/ziesocial/api/posts/create.php';
  static String get updatePost => '$baseUrl/ziesocial/api/posts/update.php';
  static String get deletePost => '$baseUrl/ziesocial/api/posts/delete.php';
  static String get readPosts => '$baseUrl/ziesocial/api/posts/read.php';

  // Social
  static String get toggleLike => '$baseUrl/ziesocial/api/likes/toggle.php';
  static String get toggleRepost => '$baseUrl/ziesocial/api/reposts/toggle.php';
  static String get toggleFollow => '$baseUrl/ziesocial/api/follows/toggle.php';
  static String get followsList => '$baseUrl/ziesocial/api/follows/list.php';
  static String get getComments => '$baseUrl/ziesocial/api/comments/read.php';
  static String get addComment => '$baseUrl/ziesocial/api/comments/create.php';
  static String get deleteComment => '$baseUrl/ziesocial/api/comments/delete.php';
  static String get notifications => '$baseUrl/ziesocial/api/notifications/list.php';
  static String get deleteNotification => '$baseUrl/ziesocial/api/notifications/delete.php';

  // Users
  static String get getUserProfile => '$baseUrl/ziesocial/api/users/profile.php';
  static String get updateProfile => '$baseUrl/ziesocial/api/users/update.php';
  static String get updateFcmToken => '$baseUrl/ziesocial/api/users/update_fcm_token.php';
  static String get updateUserStatus => '$baseUrl/ziesocial/api/users/update_status.php';
  static String get searchUsers => '$baseUrl/ziesocial/api/users/search.php';

  // Chat
  static String get getOrCreateConversation => '$baseUrl/ziesocial/api/chat/conversation/get_or_create.php';
  static String get listConversations => '$baseUrl/ziesocial/api/chat/conversation/list.php';
  static String get chatMessages => '$baseUrl/ziesocial/api/chat/messages.php';
  static String get sendMessage => '$baseUrl/ziesocial/api/chat/send_message.php';
  static String get markAsRead => '$baseUrl/ziesocial/api/chat/mark_as_read.php';
  static String get chatTyping => '$baseUrl/ziesocial/api/chat/typing.php';
  static String get pusherAuth => '$baseUrl/ziesocial/api/chat/pusher_auth.php';

  static String getImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    return '$baseUrl/ziesocial/$cleanPath';
  }
}
