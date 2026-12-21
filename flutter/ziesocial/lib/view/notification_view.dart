import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/notification_model.dart';
import 'package:ziesocial/view/chat_room_view.dart';
import 'package:ziesocial/view/comment_bottom_sheet.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class NotificationView extends StatefulWidget {
  const NotificationView({super.key});

  @override
  State<NotificationView> createState() => _NotificationViewState();
}

class _NotificationViewState extends State<NotificationView> {
  bool _isLoading = true;
  bool _allRead = false;
  String? _errorMessage;
  List<NotificationItem> _notifications = [];
  final Map<int, bool> _followingState = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchNotifications();
    });
  }

  NotificationType _parseType(String? raw) {
    switch (raw) {
      case 'like':
        return NotificationType.like;
      case 'comment':
        return NotificationType.comment;
      case 'follow':
        return NotificationType.follow;
      case 'message':
        return NotificationType.message;
      default:
        return NotificationType.mention;
    }
  }

  Future<void> _fetchNotifications() async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) {
      setState(() {
        _isLoading = false;
        _notifications = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await loginVM.apiClient.get(
        '${ApiConstants.notifications}?user_id=$userId',
      );
      final List rawList = response['data'] ?? [];
      final parsed = <NotificationItem>[];
      for (final item in rawList) {
        final map = Map<String, dynamic>.from(item as Map);
        final senderId = int.tryParse(map['sender_id']?.toString() ?? '') ?? 0;
        if (map['type'] == 'follow') {
          _followingState[senderId] = map['is_following'] == true;
        }
        parsed.add(
          NotificationItem(
            id: map['id']?.toString() ?? '',
            conversationId: map['conversation_id'] != null
                ? int.tryParse(map['conversation_id'].toString())
                : null,
            senderId: senderId,
            senderName: map['sender_name']?.toString() ?? 'Pengguna',
            senderUsername: map['sender_username']?.toString() ?? '',
            senderAvatar: map['sender_avatar']?.toString(),
            type: _parseType(map['type']?.toString()),
            message: map['message']?.toString() ?? '',
            targetPostId: map['target_post_id']?.toString(),
            targetPostImage: map['target_post_image']?.toString(),
            createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _notifications = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleFollowToggle(NotificationItem item) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final result = await context.read<ProfileViewModel>().toggleFollow(
          targetUserId: item.senderId.toString(),
          currentUserId: currentUserId,
        );
    if (!mounted || result == null) return;

    setState(() {
      _followingState[item.senderId] = result;
    });
    context.read<PostViewModel>().fetchPosts(userId: currentUserId);
    context
        .read<ProfileViewModel>()
        .fetchProfile(currentUserId, currentUserId: currentUserId);
  }

  String _formatDateTime(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  String _actionText(NotificationItem item) {
    if (item.message.trim().isNotEmpty) {
      final msg = item.message.trim();
      if (msg.startsWith(item.senderName)) {
        return msg.substring(item.senderName.length).trim();
      }
      return msg;
    }
    switch (item.type) {
      case NotificationType.follow:
        return 'mulai mengikuti Anda.';
      case NotificationType.like:
        return 'menyukai postingan Anda.';
      case NotificationType.comment:
        return 'mengomentari postingan Anda.';
      case NotificationType.message:
        return 'mengirim pesan baru.';
      case NotificationType.mention:
        return 'menyebut Anda.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: canPop
          ? AppBar(
              backgroundColor: AppColors.sidebarBg,
              elevation: 0,
              title: const Text(
                'Notifikasi',
                style: TextStyle(
                  color: AppColors.offWhite,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              iconTheme: const IconThemeData(color: AppColors.offWhite),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(height: 1, color: AppColors.borderSubtle),
              ),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.purple,
        backgroundColor: AppColors.cardDark,
        onRefresh: _fetchNotifications,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              // Card tunggal gelap persis seperti PDF halaman 2
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF121118),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF262432),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header: Notifikasi + Tandai dibaca
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                      child: Row(
                        children: [
                          const Text(
                            'Notifikasi',
                            style: TextStyle(
                              color: AppColors.offWhite,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() => _allRead = true);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  duration: Duration(seconds: 1),
                                  content: Text(
                                      'Semua notifikasi ditandai sudah dibaca.'),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              minimumSize: Size.zero,
                            ),
                            child: Text(
                              'Tandai dibaca',
                              style: TextStyle(
                                color: _allRead
                                    ? AppColors.mutedText
                                    : const Color(0xFF9B7BFF),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFF22202E),
                    ),

                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.purple),
                        ),
                      )
                    else if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 40, horizontal: 20),
                        child: Column(
                          children: [
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.mutedText, fontSize: 13),
                            ),
                            const Gap(12),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.purple,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _fetchNotifications,
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    else if (_notifications.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text(
                            'Belum ada notifikasi.',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFF1D1B28),
                        ),
                        itemBuilder: (context, index) {
                          return _buildRow(_notifications[index]);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(NotificationItem item) {
    IconData badgeIcon;
    switch (item.type) {
      case NotificationType.like:
        badgeIcon = Icons.favorite_rounded;
        break;
      case NotificationType.comment:
        badgeIcon = Icons.chat_bubble_rounded;
        break;
      case NotificationType.follow:
        badgeIcon = Icons.person_add_rounded;
        break;
      case NotificationType.message:
        badgeIcon = Icons.mail_rounded;
        break;
      case NotificationType.mention:
        badgeIcon = Icons.alternate_email_rounded;
        break;
    }

    final isFollowing = _followingState[item.senderId] == true;
    final postImageUrl =
        item.targetPostImage != null && item.targetPostImage!.isNotEmpty
            ? ApiConstants.getImageUrl(item.targetPostImage)
            : null;

    return InkWell(
      onTap: () {
        if (item.type == NotificationType.message &&
            item.conversationId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatRoomView(
                conversationId: item.conversationId!,
                otherUserId: item.senderId,
                otherName: item.senderName,
                otherAvatar: item.senderAvatar,
              ),
            ),
          );
        } else if (item.type == NotificationType.comment &&
            item.targetPostId != null &&
            item.targetPostId!.isNotEmpty) {
          CommentBottomSheet.show(context, item.targetPostId!);
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileView(userId: item.senderId.toString()),
            ),
          );
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Avatar dengan badge bulat ungu kecil di kanan bawah (PDF hal 2)
            Stack(
              clipBehavior: Clip.none,
              children: [
                ZiesocialAvatar(
                  name: item.senderName,
                  avatar: item.senderAvatar,
                  radius: 21,
                  fontSize: 15,
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF121118),
                        width: 1.6,
                      ),
                    ),
                    child: Icon(
                      badgeIcon,
                      color: Colors.white,
                      size: 10,
                    ),
                  ),
                ),
              ],
            ),
            const Gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        color: AppColors.offWhite,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                      children: [
                        TextSpan(
                          text: '${item.senderName} ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: _actionText(item)),
                      ],
                    ),
                  ),
                  const Gap(3),
                  Text(
                    _formatDateTime(item.createdAt),
                    style: const TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Gap(12),
            if (item.type == NotificationType.follow)
              GestureDetector(
                onTap: () => _handleFollowToggle(item),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isFollowing
                        ? const Color(0xFF22212B)
                        : const Color(0xFF8B5CF6),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    isFollowing ? 'Mengikuti' : 'Ikuti',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else if (postImageUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  postImageUrl,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  headers: const {'ngrok-skip-browser-warning': 'true'},
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
