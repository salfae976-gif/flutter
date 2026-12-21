import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/conversation_model.dart';
import 'package:ziesocial/service/fcm_service.dart';
import 'package:ziesocial/view/all_accounts_view.dart';
import 'package:ziesocial/view/chat_room_view.dart';
import 'package:ziesocial/view/conversation_list_view.dart';
import 'package:ziesocial/view/create_content_sheet.dart';
import 'package:ziesocial/view/explore_view.dart';
import 'package:ziesocial/view/login_view.dart';
import 'package:ziesocial/view/notification_view.dart';
import 'package:ziesocial/view/post_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/view/saved_posts_view.dart';
import 'package:ziesocial/view/shorts_view.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  // Index halaman di sidebar:
  // 0: Beranda (PostView)
  // 1: Cari / Jelajahi (ExploreView)
  // 2: Jelajahi (ExploreView)
  // 3: Reels (ShortsView)
  // 4: Pesan (ConversationListView)
  // 5: Notifikasi (NotificationView)
  // 6: Semua Akun (AllAccountsView)
  // 7: Tersimpan (SavedPostsView)
  // 8: Profil (ProfileView)
  int _selectedMenuIndex = 0;

  final FCMService _fcmService = FCMService();
  Timer? _globalChatPollingTimer;
  ChatViewModel? _chatViewModel;
  LoginViewModel? _loginViewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatViewModel = context.read<ChatViewModel>();
    _loginViewModel = context.read<LoginViewModel>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeChat();
    });
  }

  @override
  void dispose() {
    _globalChatPollingTimer?.cancel();
    if (_chatViewModel != null) {
      _chatViewModel!.onIncomingMessage = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    _updateOnlineStatus(false);
    _chatViewModel?.disposePusher();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _updateOnlineStatus(true);
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        _updateOnlineStatus(false);
        break;
      default:
        break;
    }
  }

  void _initializeChat() {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    final chatVM = context.read<ChatViewModel>();
    chatVM.initializePusher(userId);

    chatVM.onIncomingMessage = (conv) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.elevatedDark,
          duration: const Duration(seconds: 4),
          content: Row(
            children: [
              const Icon(Icons.chat_bubble_rounded,
                  color: AppColors.purpleLight, size: 18),
              const Gap(10),
              Expanded(
                child: Text(
                  '${conv.otherName}: ${conv.lastMessage ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.offWhite,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Buka',
            textColor: AppColors.purpleLight,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatRoomView(
                    conversationId: conv.id,
                    otherUserId: conv.otherUserId,
                    otherName: conv.otherName,
                    otherAvatar: conv.otherAvatar,
                  ),
                ),
              );
            },
          ),
        ),
      );
    };

    chatVM.fetchConversations(userId);

    _globalChatPollingTimer?.cancel();
    _globalChatPollingTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      chatVM.refreshConversationsSilently(userId);
    });

    try {
      _fcmService.initialize(userId);
      _fcmService.onNotificationTap = (conversationId, senderId) {
        final convList = chatVM.conversations;
        final conv = convList.firstWhere(
          (c) => c.id == conversationId,
          orElse: () => ConversationModel(
            id: conversationId,
            otherUserId: senderId,
            otherUsername: '',
            otherName: 'Chat',
          ),
        );

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatRoomView(
              conversationId: conversationId,
              otherUserId: senderId,
              otherName:
                  conv.otherName.isNotEmpty ? conv.otherName : 'Pengguna',
              otherAvatar: conv.otherAvatar,
            ),
          ),
        );
      };
    } catch (e) {
      debugPrint('FCM init error: $e');
    }

    _updateOnlineStatus(true);
  }

  void _updateOnlineStatus(bool isOnline) {
    final userId = _loginViewModel?.user?.id;
    if (userId == null) return;

    try {
      _loginViewModel?.apiClient.post(
        ApiConstants.updateUserStatus,
        body: {
          'user_id': userId,
          'is_online': isOnline ? 1 : 0,
        },
      );
    } catch (_) {}
  }

  void _logout(BuildContext context) {
    _globalChatPollingTimer?.cancel();
    _updateOnlineStatus(false);
    context.read<ChatViewModel>().disposePusher();
    context.read<LoginViewModel>().logout();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginView()),
      (route) => false,
    );
  }

  void _selectMenu(int index) {
    setState(() {
      _selectedMenuIndex = index;
    });

    if (index == 8) {
      final uid = context.read<LoginViewModel>().user?.id;
      if (uid != null && uid.isNotEmpty) {
        context.read<ProfileViewModel>().fetchProfile(uid, currentUserId: uid);
      }
    }
  }

  int _pageStackIndex(int menuIndex) {
    switch (menuIndex) {
      case 0:
        return 0; // Beranda
      case 1:
      case 2:
        return 1; // Cari & Jelajahi
      case 3:
        return 2; // Reels
      case 4:
        return 3; // Pesan
      case 5:
        return 4; // Notifikasi
      case 6:
        return 5; // Semua Akun
      case 7:
        return 6; // Tersimpan
      case 8:
        return 7; // Profil
      default:
        return 0;
    }
  }

  Widget _buildPagesStack() {
    return IndexedStack(
      index: _pageStackIndex(_selectedMenuIndex),
      children: [
        PostView(
          onOpenSearch: () => _selectMenu(2),
          onOpenAllAccounts: () => _selectMenu(6),
          onSwitchAccount: () => _logout(context),
        ),
        const ExploreView(),
        const ShortsView(),
        ConversationListView(isVisible: _selectedMenuIndex == 4),
        const NotificationView(),
        const AllAccountsView(),
        const SavedPostsView(),
        ProfileView(
          onLogout: () => _logout(context),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 860;

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        body: Row(
          children: [
            _buildDesktopSidebar(context),
            Expanded(
              child: _buildPagesStack(),
            ),
          ],
        ),
      );
    }

    // Mobile Layout matching the exact same dark + purple aesthetic
    return _buildMobileScaffold(context);
  }

  Widget _buildDesktopSidebar(BuildContext context) {
    final user = context.watch<LoginViewModel>().user;
    final unreadCount = context.watch<ChatViewModel>().totalUnreadCount;

    return Container(
      width: 242,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBg,
        border: Border(
          right: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Brand Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 16, 20),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _selectMenu(0),
                child: const Row(
                  children: [
                    ZiesocialLogoBadge(size: 34, borderRadius: 10),
                    Gap(12),
                    Text(
                      'Ziesocial',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.offWhite,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _SidebarItem(
                    label: 'Beranda',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    isActive: _selectedMenuIndex == 0,
                    onTap: () => _selectMenu(0),
                  ),
                  _SidebarItem(
                    label: 'Cari',
                    icon: Icons.search_rounded,
                    activeIcon: Icons.search_rounded,
                    isActive: _selectedMenuIndex == 1,
                    onTap: () => _selectMenu(1),
                  ),
                  _SidebarItem(
                    label: 'Jelajahi',
                    icon: Icons.explore_outlined,
                    activeIcon: Icons.explore_rounded,
                    isActive: _selectedMenuIndex == 2,
                    onTap: () => _selectMenu(2),
                  ),
                  _SidebarItem(
                    label: 'Reels',
                    icon: Icons.movie_creation_outlined,
                    activeIcon: Icons.movie_creation_rounded,
                    isActive: _selectedMenuIndex == 3,
                    subtleActiveFill: true,
                    onTap: () => _selectMenu(3),
                  ),
                  _SidebarItem(
                    label: 'Pesan',
                    icon: Icons.chat_bubble_outline_rounded,
                    activeIcon: Icons.chat_bubble_rounded,
                    isActive: _selectedMenuIndex == 4,
                    badgeCount: unreadCount,
                    onTap: () => _selectMenu(4),
                  ),
                  _SidebarItem(
                    label: 'Notifikasi',
                    icon: Icons.favorite_border_rounded,
                    activeIcon: Icons.favorite_rounded,
                    isActive: _selectedMenuIndex == 5,
                    showRedDot: true,
                    onTap: () => _selectMenu(5),
                  ),
                  _SidebarItem(
                    label: 'Buat',
                    icon: Icons.add_box_outlined,
                    activeIcon: Icons.add_box_rounded,
                    isActive: false,
                    onTap: () => CreateContentSheet.show(context),
                  ),
                  _SidebarItem(
                    label: 'Semua Akun',
                    icon: Icons.people_outline_rounded,
                    activeIcon: Icons.people_rounded,
                    isActive: _selectedMenuIndex == 6,
                    onTap: () => _selectMenu(6),
                  ),
                  _SidebarItem(
                    label: 'Tersimpan',
                    icon: Icons.bookmark_border_rounded,
                    activeIcon: Icons.bookmark_rounded,
                    isActive: _selectedMenuIndex == 7,
                    onTap: () => _selectMenu(7),
                  ),
                  _SidebarItem(
                    label: 'Profil',
                    isActive: _selectedMenuIndex == 8,
                    leadingWidget: ZiesocialAvatar(
                      name: user?.name ?? user?.username ?? 'U',
                      avatar: user?.avatar,
                      radius: 11,
                      fontSize: 10,
                    ),
                    onTap: () => _selectMenu(8),
                  ),
                ],
              ),
            ),

            // Bottom Divider + Keluar Button
            const Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _logout(context),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: AppColors.heartRed,
                        size: 20,
                      ),
                      Gap(14),
                      Text(
                        'Keluar',
                        style: TextStyle(
                          color: AppColors.heartRed,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileScaffold(BuildContext context) {
    final unread = context.watch<ChatViewModel>().totalUnreadCount;
    final hideAppBar = _selectedMenuIndex == 1 ||
        _selectedMenuIndex == 2 ||
        _selectedMenuIndex == 3 ||
        _selectedMenuIndex == 4 ||
        _selectedMenuIndex == 5;

    final mobileNavIdx = _selectedMenuIndex == 0
        ? 0
        : (_selectedMenuIndex == 1 || _selectedMenuIndex == 2)
            ? 1
            : _selectedMenuIndex == 3
                ? 3
                : _selectedMenuIndex == 8
                    ? 4
                    : 0;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: hideAppBar
          ? null
          : AppBar(
              backgroundColor: AppColors.sidebarBg,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              toolbarHeight: 58,
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(1),
                child: Divider(
                    height: 1, thickness: 1, color: AppColors.borderSubtle),
              ),
              title: const Row(
                children: [
                  ZiesocialLogoBadge(size: 30, borderRadius: 9),
                  Gap(10),
                  Text(
                    'Ziesocial',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.offWhite,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Semua Akun',
                  onPressed: () => _selectMenu(6),
                  icon: const Icon(
                    Icons.people_outline_rounded,
                    color: AppColors.offWhite,
                    size: 22,
                  ),
                ),
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationView(),
                      ),
                    );
                  },
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.favorite_border_rounded,
                        color: AppColors.offWhite,
                        size: 22,
                      ),
                      Positioned(
                        right: -1,
                        top: -1,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.heartRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Pesan',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ConversationListView(),
                      ),
                    );
                  },
                  icon: unread > 0
                      ? Badge(
                          backgroundColor: AppColors.purple,
                          label: Text(
                            unread > 99 ? '99+' : '$unread',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          child: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: AppColors.offWhite,
                            size: 21,
                          ),
                        )
                      : const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppColors.offWhite,
                          size: 21,
                        ),
                ),
                const Gap(4),
              ],
            ),
      body: _buildPagesStack(),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.sidebarBg,
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMobileNavItem(
                  label: 'Beranda',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  isSelected: mobileNavIdx == 0,
                  onTap: () => _selectMenu(0),
                ),
                _buildMobileNavItem(
                  label: 'Jelajahi',
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  isSelected: mobileNavIdx == 1,
                  onTap: () => _selectMenu(2),
                ),
                GestureDetector(
                  onTap: () => CreateContentSheet.show(context),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                _buildMobileNavItem(
                  label: 'Reels',
                  icon: Icons.movie_creation_outlined,
                  activeIcon: Icons.movie_creation_rounded,
                  isSelected: mobileNavIdx == 3,
                  onTap: () => _selectMenu(3),
                ),
                _buildMobileNavItem(
                  label: 'Profil',
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  isSelected: mobileNavIdx == 4,
                  onTap: () => _selectMenu(8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileNavItem({
    required String label,
    required IconData icon,
    required IconData activeIcon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 62,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? AppColors.purpleLight : AppColors.mutedText,
              size: 22,
            ),
            const Gap(3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color:
                    isSelected ? AppColors.purpleLight : AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? activeIcon;
  final Widget? leadingWidget;
  final bool isActive;
  final bool subtleActiveFill;
  final bool showRedDot;
  final int badgeCount;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.label,
    this.icon,
    this.activeIcon,
    this.leadingWidget,
    required this.isActive,
    this.subtleActiveFill = false,
    this.showRedDot = false,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isActive
        ? (subtleActiveFill
            ? const Color(0xFF1E1C28)
            : AppColors.purpleTint)
        : Colors.transparent;
    final fgColor = isActive ? AppColors.purpleLight : AppColors.offWhite;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          hoverColor: AppColors.elevatedDark,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                if (leadingWidget != null)
                  Container(
                    decoration: isActive
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.purple,
                              width: 1.5,
                            ),
                          )
                        : null,
                    child: leadingWidget,
                  )
                else
                  Icon(
                    isActive ? (activeIcon ?? icon) : icon,
                    color: fgColor,
                    size: 21,
                  ),
                const Gap(14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    constraints:
                        const BoxConstraints(minWidth: 20, minHeight: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.purple,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (showRedDot)
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.heartRed,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
