import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/model/user_profile_model.dart';
import 'package:ziesocial/view/chat_room_view.dart';
import 'package:ziesocial/view/comment_bottom_sheet.dart';
import 'package:ziesocial/view/edit_post_view.dart';
import 'package:ziesocial/view/edit_profile_view.dart';
import 'package:ziesocial/view/login_view.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class ProfileView extends StatefulWidget {
  final String? userId; // Jika null, tampilkan profil user yang sedang login
  final VoidCallback? onLogout;

  const ProfileView({super.key, this.userId, this.onLogout});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  // 0: POSTINGAN, 1: REPOST, 2: TERSIMPAN (default sesuai PDF hal 3)
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  void _loadProfile() {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    final targetId = widget.userId ?? currentUserId;
    if (targetId != null && targetId.isNotEmpty) {
      context.read<ProfileViewModel>().fetchProfile(
            targetId,
            currentUserId: currentUserId,
          );
    }
  }

  void _openEditProfile(UserProfileModel profile) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileView(profile: profile),
      ),
    );
    if (updated == true && mounted) {
      _loadProfile();
    }
  }

  void _performLogout() {
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }
    context.read<ChatViewModel>().disposePusher();
    context.read<LoginViewModel>().logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginView()),
      (route) => false,
    );
  }

  Future<void> _showStatusPicker() async {
    const statuses = [
      'Lagi berkarya',
      'Sedang santai',
      'Online terus',
      'Lagi sibuk',
      'Hunting foto',
    ];
    final loginVM = context.read<LoginViewModel>();
    final selected = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF18171F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        title: const Text(
          'Pilih Status',
          style: TextStyle(
            color: AppColors.offWhite,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        children: statuses.map((s) {
          final isCurrent = s == loginVM.statusLabel;
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, s),
            child: Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 14)),
                const Gap(10),
                Expanded(
                  child: Text(
                    s,
                    style: TextStyle(
                      color: isCurrent
                          ? AppColors.purpleLight
                          : AppColors.offWhite,
                      fontWeight:
                          isCurrent ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (isCurrent)
                  const Icon(Icons.check_rounded,
                      color: AppColors.purpleLight, size: 18),
              ],
            ),
          );
        }).toList(),
      ),
    );
    if (selected != null && mounted) {
      loginVM.setStatusLabel(selected);
    }
  }

  Future<void> _startChat(
      BuildContext context, UserProfileModel profile) async {
    final currentUserId = context.read<LoginViewModel>().user?.intId;
    final otherUserId = int.tryParse(profile.id);
    if (currentUserId == null || otherUserId == null || currentUserId == 0) {
      return;
    }

    final chatVM = context.read<ChatViewModel>();
    final conversationId =
        await chatVM.getOrCreateConversation(currentUserId, otherUserId);

    if (conversationId != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatRoomView(
            conversationId: conversationId,
            otherUserId: otherUserId,
            otherName: profile.name,
            otherAvatar: profile.avatar,
          ),
        ),
      );
    } else if (context.mounted && chatVM.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(chatVM.error!)),
      );
    }
  }

  Future<void> _confirmDeleteProfilePost(PostModel post) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final confirmed = await showZiesocialDeletePostDialog(context);
    if (!confirmed || !mounted) return;

    final success = await context.read<PostViewModel>().deletePost(
          postId: post.id,
          userId: currentUserId,
        );
    if (success && mounted) {
      context.read<ProfileViewModel>().removeDeletedPost(post.id);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Postingan berhasil dihapus.'
                : (context.read<PostViewModel>().errorMessage ??
                    'Gagal menghapus postingan.'),
          ),
        ),
      );
    }
  }

  void _showPostDetailDialog(PostModel post) {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    final isOwnPost = currentUserId != null &&
        currentUserId.isNotEmpty &&
        (post.author?.id == currentUserId ||
            widget.userId == null ||
            widget.userId == currentUserId);

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF18171F),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (post.image != null && post.image!.isNotEmpty)
                    Image.network(
                      post.imageUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      headers: const {'ngrok-skip-browser-warning': 'true'},
                      errorBuilder: (_, _, _) => Container(
                        height: 180,
                        color: AppColors.elevatedDark,
                        child: const Center(
                          child: Icon(Icons.broken_image_outlined,
                              size: 40, color: AppColors.subtleText),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.favorite_rounded,
                                size: 18, color: AppColors.heartRed),
                            const Gap(5),
                            Text(
                              '${post.likeCount} suka',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.offWhite,
                              ),
                            ),
                            const Gap(16),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                Navigator.pop(dialogContext);
                                CommentBottomSheet.show(context, post.id);
                              },
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 16,
                                    color: AppColors.purpleLight,
                                  ),
                                  const Gap(5),
                                  Text(
                                    '${post.commentCount} komentar',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.offWhite,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (post.caption.isNotEmpty) ...[
                          const Gap(12),
                          Text(
                            post.caption,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.offWhite,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const Gap(16),
                        if (isOwnPost) ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    Navigator.pop(dialogContext);
                                    final updated = await Navigator.push<bool>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditPostView(post: post),
                                      ),
                                    );
                                    if (updated == true && mounted) {
                                      _loadProfile();
                                      context
                                          .read<PostViewModel>()
                                          .fetchPosts(userId: currentUserId);
                                    }
                                  },
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 16, color: AppColors.purpleLight),
                                  label: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      color: AppColors.purpleLight,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.borderSubtle),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const Gap(10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(dialogContext);
                                    _confirmDeleteProfilePost(post);
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 16),
                                  label: const Text(
                                    'Hapus',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.heartRed,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Gap(8),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text(
                              'Tutup',
                              style: TextStyle(
                                color: AppColors.purpleLight,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleFollow(UserProfileModel profile) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    await context.read<ProfileViewModel>().toggleFollow(
          targetUserId: profile.id,
          currentUserId: currentUserId,
        );
    if (mounted) {
      context.read<PostViewModel>().fetchPosts(userId: currentUserId);
    }
  }

  Future<void> _confirmUnfollow(UserProfileModel profile) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final shouldUnfollow = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF18171F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        title: Text(
          'Batal Mengikuti @${profile.username}?',
          style: const TextStyle(color: AppColors.offWhite, fontSize: 18),
        ),
        content: const Text(
          'Apakah Anda yakin ingin berhenti mengikuti akun ini?',
          style: TextStyle(color: AppColors.mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.purpleLight)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Batal Mengikuti',
                style: TextStyle(color: AppColors.heartRed)),
          ),
        ],
      ),
    );

    if (shouldUnfollow == true && mounted) {
      await context.read<ProfileViewModel>().toggleFollow(
            targetUserId: profile.id,
            currentUserId: currentUserId,
          );
      if (mounted) {
        context.read<PostViewModel>().fetchPosts(userId: currentUserId);
      }
    }
  }

  void _showFollowListSheet(UserProfileModel profile, String type) {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
      builder: (bottomCtx) => _FollowListBottomSheet(
        profileId: profile.id,
        type: type,
        currentUserId: currentUserId,
        onFollowChanged: () {
          if (mounted) {
            _loadProfile();
            context.read<PostViewModel>().fetchPosts(userId: currentUserId);
          }
        },
        onUserTapped: (targetUserId) async {
          Navigator.pop(bottomCtx);
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileView(userId: targetUserId),
            ),
          );
          if (mounted) _loadProfile();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<LoginViewModel>().user?.id;
    final statusLabel = context.watch<LoginViewModel>().statusLabel;
    final postVM = context.watch<PostViewModel>();

    return Consumer<ProfileViewModel>(
      builder: (context, vm, _) {
        if (vm.isLoading && vm.profile == null) {
          return const Scaffold(
            backgroundColor: AppColors.bgDark,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.purple),
            ),
          );
        }

        if (vm.errorMessage != null && vm.profile == null) {
          return Scaffold(
            backgroundColor: AppColors.bgDark,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: AppColors.heartRed, size: 48),
                    const Gap(12),
                    Text(
                      vm.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.offWhite,
                      ),
                    ),
                    const Gap(16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.purple,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _loadProfile,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final profile = vm.profile;
        if (profile == null) {
          return const Scaffold(
            backgroundColor: AppColors.bgDark,
            body: Center(
              child: Text(
                'Data profil tidak ditemukan.',
                style: TextStyle(color: AppColors.mutedText),
              ),
            ),
          );
        }

        final isOwnProfile =
            widget.userId == null || widget.userId == currentUserId;

        final displayPosts = _selectedTab == 0
            ? profile.posts
            : (_selectedTab == 1 ? postVM.repostedPosts : postVM.savedPosts);

        return Scaffold(
          backgroundColor: const Color(0xFF09090C),
          appBar: widget.userId != null
              ? AppBar(
                  backgroundColor: AppColors.sidebarBg,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  title: Text(
                    profile.username.isNotEmpty
                        ? profile.username
                        : profile.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.offWhite,
                    ),
                  ),
                  centerTitle: true,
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
            onRefresh: () async => _loadProfile(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 680;
                final hPad = isWide ? 36.0 : 16.0;

                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(hPad, 18, hPad, 32),
                  children: [
                    // Kartu Profil Utama (PDF hal 3 & 8)
                    Container(
                      padding: EdgeInsets.all(isWide ? 28 : 18),
                      decoration: BoxDecoration(
                        color: AppColors.cardDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: isWide
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ZiesocialAvatar(
                                  name: profile.name.isNotEmpty
                                      ? profile.name
                                      : profile.username,
                                  avatar: profile.avatar,
                                  radius: 44,
                                  showRing: true,
                                  ringColor: AppColors.purple,
                                  ringWidth: 1.8,
                                  fontSize: 32,
                                ),
                                const Gap(30),
                                Expanded(
                                  child: _buildProfileInfoColumn(
                                    profile: profile,
                                    isOwnProfile: isOwnProfile,
                                    statusLabel: statusLabel,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ZiesocialAvatar(
                                      name: profile.name.isNotEmpty
                                          ? profile.name
                                          : profile.username,
                                      avatar: profile.avatar,
                                      radius: 36,
                                      showRing: true,
                                      ringColor: AppColors.purple,
                                      ringWidth: 1.8,
                                      fontSize: 26,
                                    ),
                                    const Gap(18),
                                    Expanded(
                                      child: Wrap(
                                        spacing: 14,
                                        runSpacing: 8,
                                        children: [
                                          _buildStatInline(
                                              profile.postCount, 'postingan'),
                                          GestureDetector(
                                            onTap: () => _showFollowListSheet(
                                                profile, 'followers'),
                                            child: _buildStatInline(
                                                profile.followersCount,
                                                'pengikut'),
                                          ),
                                          GestureDetector(
                                            onTap: () => _showFollowListSheet(
                                                profile, 'following'),
                                            child: _buildStatInline(
                                                profile.followingCount,
                                                'mengikuti'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Gap(14),
                                _buildHeaderBadges(
                                  profile: profile,
                                  statusLabel: statusLabel,
                                ),
                                const Gap(6),
                                Text(
                                  profile.bio.isNotEmpty
                                      ? profile.bio
                                      : profile.name,
                                  style: const TextStyle(
                                    color: AppColors.offWhite,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const Gap(14),
                                _buildProfileActionButtons(
                                  profile: profile,
                                  isOwnProfile: isOwnProfile,
                                ),
                              ],
                            ),
                    ),

                    const Gap(24),

                    // Hairline Divider + Centered Tabs dengan garis ungu di ATAS (PDF hal 3)
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.borderSubtle),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ProfileTopTab(
                            label: 'POSTINGAN',
                            icon: Icons.grid_on_rounded,
                            isSelected: _selectedTab == 0,
                            onTap: () => setState(() => _selectedTab = 0),
                          ),
                          _ProfileTopTab(
                            label: 'REPOST',
                            icon: Icons.repeat_rounded,
                            isSelected: _selectedTab == 1,
                            onTap: () => setState(() => _selectedTab = 1),
                          ),
                          _ProfileTopTab(
                            label: 'TERSIMPAN',
                            icon: Icons.bookmark_border_rounded,
                            isSelected: _selectedTab == 2,
                            onTap: () => setState(() => _selectedTab = 2),
                          ),
                        ],
                      ),
                    ),

                    const Gap(18),

                    // Grid Postingan / Repost / Tersimpan
                    if (displayPosts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 56),
                        child: Column(
                          children: [
                            Icon(
                              _selectedTab == 0
                                  ? Icons.grid_on_rounded
                                  : (_selectedTab == 1
                                      ? Icons.repeat_rounded
                                      : Icons.bookmark_border_rounded),
                              size: 44,
                              color: AppColors.subtleText,
                            ),
                            const Gap(10),
                            Text(
                              _selectedTab == 0
                                  ? 'Belum ada postingan'
                                  : (_selectedTab == 1
                                      ? 'Belum ada postingan repost'
                                      : 'Belum ada postingan tersimpan'),
                              style: const TextStyle(
                                color: AppColors.offWhite,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: displayPosts.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth >= 900
                              ? 4
                              : (isWide ? 3 : 2),
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemBuilder: (context, index) {
                          final post = displayPosts[index];
                          return GestureDetector(
                            onTap: () => _showPostDetailDialog(post),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                color: AppColors.cardDark,
                                child: (post.image != null &&
                                        post.image!.isNotEmpty)
                                    ? Image.network(
                                        post.imageUrl,
                                        fit: BoxFit.cover,
                                        headers: const {
                                          'ngrok-skip-browser-warning': 'true',
                                        },
                                        errorBuilder: (_, _, _) => Container(
                                          color: AppColors.elevatedDark,
                                          child: const Center(
                                            child: Icon(
                                              Icons.broken_image_outlined,
                                              color: AppColors.subtleText,
                                              size: 32,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: AppColors.elevatedDark,
                                        padding: const EdgeInsets.all(12),
                                        alignment: Alignment.center,
                                        child: Text(
                                          post.caption,
                                          maxLines: 4,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.offWhite,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileInfoColumn({
    required UserProfileModel profile,
    required bool isOwnProfile,
    required String statusLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            _buildHeaderBadges(profile: profile, statusLabel: statusLabel),
            _buildProfileActionButtons(
                profile: profile, isOwnProfile: isOwnProfile),
          ],
        ),
        const Gap(14),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatInline(profile.postCount, 'postingan'),
            const Gap(22),
            GestureDetector(
              onTap: () => _showFollowListSheet(profile, 'followers'),
              child: _buildStatInline(profile.followersCount, 'pengikut'),
            ),
            const Gap(22),
            GestureDetector(
              onTap: () => _showFollowListSheet(profile, 'following'),
              child: _buildStatInline(profile.followingCount, 'mengikuti'),
            ),
          ],
        ),
        const Gap(12),
        Text(
          profile.name,
          style: const TextStyle(
            color: AppColors.offWhite,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        if (profile.bio.isNotEmpty) ...[
          const Gap(3),
          Text(
            profile.bio,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHeaderBadges({
    required UserProfileModel profile,
    required String statusLabel,
  }) {
    final displayUsername =
        profile.username.isNotEmpty ? profile.username : profile.name;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          displayUsername,
          style: const TextStyle(
            color: AppColors.offWhite,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Gap(2),
        const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: AppColors.offWhite,
          size: 19,
        ),
        const Gap(6),
        const Icon(
          Icons.verified_rounded,
          color: AppColors.purpleLight,
          size: 18,
        ),
        const Gap(8),
        // Status pill "✨ Lagi berkarya" (PDF hal 3 & 8)
        GestureDetector(
          onTap: _showStatusPicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.purpleTint,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF4C3688),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('✨', style: TextStyle(fontSize: 11)),
                const Gap(5),
                Text(
                  statusLabel,
                  style: const TextStyle(
                    color: AppColors.purpleLight,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileActionButtons({
    required UserProfileModel profile,
    required bool isOwnProfile,
  }) {
    if (isOwnProfile) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openEditProfile(profile),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF22212B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF333142)),
              ),
              child: const Text(
                'Edit Profil',
                style: TextStyle(
                  color: AppColors.offWhite,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: _performLogout,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.dangerBorder),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.logout_rounded,
                      color: AppColors.heartRed, size: 14),
                  Gap(6),
                  Text(
                    'Keluar',
                    style: TextStyle(
                      color: AppColors.heartRed,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        GestureDetector(
          onTap: () => profile.isFollowing
              ? _confirmUnfollow(profile)
              : _handleFollow(profile),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              color: profile.isFollowing
                  ? const Color(0xFF22212B)
                  : AppColors.purple,
              borderRadius: BorderRadius.circular(18),
              border: profile.isFollowing
                  ? Border.all(color: const Color(0xFF333142))
                  : null,
            ),
            child: Text(
              profile.isFollowing
                  ? 'Mengikuti'
                  : (profile.isFollowedBy ? 'Ikuti Balik' : 'Ikuti'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _startChat(context, profile),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF22212B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF333142)),
            ),
            child: const Text(
              'Kirim Pesan',
              style: TextStyle(
                color: AppColors.offWhite,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatInline(int count, String label) {
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$count ',
            style: const TextStyle(
              color: AppColors.offWhite,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
            ),
          ),
          TextSpan(
            text: label,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w400,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTopTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProfileTopTab({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = isSelected ? AppColors.purpleLight : AppColors.mutedText;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF191722) : Colors.transparent,
          border: Border(
            top: BorderSide(
              color: isSelected ? AppColors.purple : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 15),
            const Gap(7),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowListBottomSheet extends StatefulWidget {
  final String profileId;
  final String type;
  final String currentUserId;
  final VoidCallback onFollowChanged;
  final Future<void> Function(String userId) onUserTapped;

  const _FollowListBottomSheet({
    required this.profileId,
    required this.type,
    required this.currentUserId,
    required this.onFollowChanged,
    required this.onUserTapped,
  });

  @override
  State<_FollowListBottomSheet> createState() => _FollowListBottomSheetState();
}

class _FollowListBottomSheetState extends State<_FollowListBottomSheet> {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadList();
  }

  Future<void> _loadList() async {
    setState(() => _isLoading = true);
    final data = await context.read<ProfileViewModel>().fetchFollowList(
          userId: widget.profileId,
          type: widget.type,
          currentUserId: widget.currentUserId,
        );
    if (!mounted) return;
    setState(() {
      _items = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.type == 'followers' ? 'Pengikut' : 'Mengikuti';

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (sheetCtx, scrollController) {
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Text(
                    '$title (${_items.length})',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.offWhite,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.mutedText),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.purple),
                    )
                  : _items.isEmpty
                      ? Center(
                          child: Text(
                            'Belum ada ${title.toLowerCase()}',
                            style: const TextStyle(color: AppColors.mutedText),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          itemCount: _items.length,
                          itemBuilder: (_, index) {
                            final item = _items[index];
                            final itemUserId = item['id'].toString();
                            final isFollowingItem =
                                item['is_following'] == true;
                            final isSelf = itemUserId == widget.currentUserId;

                            return ListTile(
                              leading: ZiesocialAvatar(
                                name: item['name']?.toString() ?? '?',
                                avatar: item['avatar']?.toString(),
                                radius: 20,
                              ),
                              title: Text(
                                item['name']?.toString() ?? '',
                                style: const TextStyle(
                                  color: AppColors.offWhite,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '@${item['username'] ?? ''}',
                                style: const TextStyle(
                                    color: AppColors.mutedText),
                              ),
                              trailing: isSelf
                                  ? null
                                  : GestureDetector(
                                      onTap: () async {
                                        await context
                                            .read<ProfileViewModel>()
                                            .toggleFollow(
                                              targetUserId: itemUserId,
                                              currentUserId:
                                                  widget.currentUserId,
                                            );
                                        if (!mounted) return;
                                        setState(() {
                                          item['is_following'] =
                                              !isFollowingItem;
                                        });
                                        widget.onFollowChanged();
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isFollowingItem
                                              ? const Color(0xFF22212B)
                                              : AppColors.purple,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                        child: Text(
                                          isFollowingItem
                                              ? 'Mengikuti'
                                              : 'Ikuti',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                              onTap: () => widget.onUserTapped(itemUserId),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
