import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/view/comment_bottom_sheet.dart';
import 'package:ziesocial/view/edit_post_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/stories_tray.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class PostView extends StatefulWidget {
  final VoidCallback? onOpenSearch;
  final VoidCallback? onOpenAllAccounts;
  final VoidCallback? onSwitchAccount;

  const PostView({
    super.key,
    this.onOpenSearch,
    this.onOpenAllAccounts,
    this.onSwitchAccount,
  });

  @override
  State<PostView> createState() => _PostViewState();
}

class _PostViewState extends State<PostView> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _suggestedUsers = [];
  bool _loadingSuggested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<LoginViewModel>().user?.id;
      context.read<PostViewModel>().fetchPosts(userId: userId);
      _fetchSuggestedUsers();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchSuggestedUsers() async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) return;

    setState(() => _loadingSuggested = true);
    try {
      final res = await loginVM.apiClient
          .get('${ApiConstants.searchUsers}?user_id=$userId');
      final raw = (res['data'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _suggestedUsers = raw
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((u) => u['id'].toString() != userId)
            .take(5)
            .toList();
        _loadingSuggested = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSuggested = false);
    }
  }

  Future<void> _toggleSuggestedFollow(Map<String, dynamic> user) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final targetId = user['id'].toString();
    final result = await context.read<ProfileViewModel>().toggleFollow(
          targetUserId: targetId,
          currentUserId: currentUserId,
        );
    if (!mounted || result == null) return;

    setState(() => user['is_following'] = result);
    context.read<PostViewModel>().fetchPosts(userId: currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<LoginViewModel>().user?.id;
    final query = _searchController.text.trim().toLowerCase();

    return Container(
      color: AppColors.bgDark,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showRightPanel = constraints.maxWidth >= 920;

          final feedColumn = Consumer<PostViewModel>(
            builder: (context, viewModel, _) {
              final filteredPosts = query.isEmpty
                  ? viewModel.posts
                  : viewModel.posts.where((p) {
                      final caption = p.caption.toLowerCase();
                      final authorName = p.author?.name.toLowerCase() ?? '';
                      final authorUser = p.author?.username.toLowerCase() ?? '';
                      return caption.contains(query) ||
                          authorName.contains(query) ||
                          authorUser.contains(query);
                    }).toList();

              if (viewModel.isLoading && viewModel.posts.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.purple),
                );
              }

              if (viewModel.hasError && viewModel.posts.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: AppColors.cardDark,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_off_rounded,
                            color: AppColors.purpleLight,
                            size: 44,
                          ),
                        ),
                        const Gap(16),
                        Text(
                          viewModel.errorMessage ?? 'Gagal memuat postingan',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.offWhite,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Gap(14),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            viewModel.fetchPosts(userId: userId);
                            _fetchSuggestedUsers();
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                color: AppColors.purple,
                backgroundColor: AppColors.cardDark,
                onRefresh: () async {
                  await Future.wait([
                    viewModel.refreshPosts(userId: userId),
                    _fetchSuggestedUsers(),
                  ]);
                },
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    showRightPanel ? 24 : 14,
                    16,
                    showRightPanel ? 16 : 14,
                    32,
                  ),
                  itemCount:
                      filteredPosts.isEmpty ? 2 : filteredPosts.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Search bar dengan border ungu tipis (sesuai PDF hal 6)
                          Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: const Color(0xFF121118),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: const Color(0xFF6D4AFF),
                                width: 1.2,
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                color: AppColors.offWhite,
                                fontSize: 13.5,
                              ),
                              cursorColor: AppColors.purpleLight,
                              decoration: InputDecoration(
                                hintText:
                                    'Cari caption, nama, atau username...',
                                hintStyle: const TextStyle(
                                  color: AppColors.subtleText,
                                  fontSize: 13.5,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: AppColors.subtleText,
                                  size: 20,
                                ),
                                suffixIcon: query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: AppColors.mutedText,
                                        ),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {});
                                        },
                                      )
                                    : null,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const Gap(12),
                          // Stories & Notes Tray (PDF hal 1 & 7)
                          const StoriesTray(),
                          const Gap(10),
                        ],
                      );
                    }

                    if (filteredPosts.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 64),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.photo_library_outlined,
                              size: 46,
                              color: AppColors.subtleText,
                            ),
                            const Gap(12),
                            Text(
                              query.isNotEmpty
                                  ? 'Tidak ada postingan cocok dengan "$query"'
                                  : 'Belum ada postingan terbaru',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.offWhite,
                              ),
                            ),
                            const Gap(4),
                            const Text(
                              'Bagikan momen pertama Anda di Ziesocial!',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final post = filteredPosts[index - 1];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _PostCard(post: post),
                    );
                  },
                ),
              );
            },
          );

          if (!showRightPanel) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: feedColumn,
              ),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: feedColumn,
                  ),
                ),
              ),
              SizedBox(
                width: 312,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(10, 16, 24, 24),
                  child: _buildRightSidebar(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRightSidebar() {
    final user = context.watch<LoginViewModel>().user;
    final displayUsername =
        user?.username.isNotEmpty == true ? user!.username : (user?.name ?? 'user');
    final displayName = user?.name.isNotEmpty == true ? user!.name : displayUsername;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kartu Akun Aktif (PDF hal 6)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              ZiesocialAvatar(
                name: displayName,
                avatar: user?.avatar,
                radius: 21,
                fontSize: 15,
              ),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayUsername,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.offWhite,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: widget.onSwitchAccount,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                ),
                child: const Text(
                  'Ganti',
                  style: TextStyle(
                    color: AppColors.purpleLight,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Gap(16),

        // Kartu Disarankan untuk Anda (PDF hal 1, 6, 9)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Disarankan untuk Anda',
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onOpenAllAccounts,
                    child: const Text(
                      'Lihat semua',
                      style: TextStyle(
                        color: AppColors.offWhite,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const Gap(14),
              if (_loadingSuggested)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.purple,
                      ),
                    ),
                  ),
                )
              else if (_suggestedUsers.isEmpty)
                const Text(
                  'Belum ada saran akun.',
                  style: TextStyle(color: AppColors.subtleText, fontSize: 12),
                )
              else
                ..._suggestedUsers.map((u) {
                  final isFollowing = u['is_following'] == true;
                  final name = u['name']?.toString() ?? 'Pengguna';
                  final username = u['username']?.toString() ?? '';
                  final avatar = u['avatar']?.toString();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ProfileView(userId: u['id'].toString()),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          ZiesocialAvatar(
                            name: name,
                            avatar: avatar,
                            radius: 18,
                            fontSize: 13,
                          ),
                          const Gap(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.offWhite,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                Text(
                                  username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Gap(6),
                          GestureDetector(
                            onTap: () => _toggleSuggestedFollow(u),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isFollowing
                                    ? const Color(0xFF22212B)
                                    : AppColors.purple,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                isFollowing ? 'Mengikuti' : 'Ikuti',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const Gap(18),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            '© 2026 Ziesocial — Connect. Share. Discover.',
            style: TextStyle(
              color: AppColors.subtleText,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _PostCard extends StatefulWidget {
  final PostModel post;

  const _PostCard({required this.post});

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard>
    with SingleTickerProviderStateMixin {
  bool _showHeartAnim = false;
  late AnimationController _heartAnimController;
  late Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _heartScale = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _heartAnimController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _heartAnimController.dispose();
    super.dispose();
  }

  void _triggerDoubleTapLike() {
    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;

    if (!widget.post.isLiked) {
      context.read<PostViewModel>().toggleLike(
            postId: widget.post.id,
            userId: userId,
          );
    }

    setState(() => _showHeartAnim = true);
    _heartAnimController.forward(from: 0).then((_) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _showHeartAnim = false);
      });
    });
  }

  void _handleLike(BuildContext context) {
    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;
    context.read<PostViewModel>().toggleLike(
          postId: widget.post.id,
          userId: userId,
        );
  }

  Future<void> _handleRepost(BuildContext context) async {
    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;

    final result = await context.read<PostViewModel>().toggleRepost(
          postId: widget.post.id,
          userId: userId,
        );
    if (!context.mounted || result == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          result ? 'Postingan berhasil di-repost!' : 'Repost dibatalkan.',
        ),
      ),
    );
  }

  void _toggleBookmark() {
    final postVM = context.read<PostViewModel>();
    postVM.toggleSave(widget.post.id);
    final saved = postVM.isSaved(widget.post.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          saved ? 'Disimpan ke Tersimpan' : 'Dihapus dari Tersimpan',
        ),
      ),
    );
  }

  void _handleShare() {
    Clipboard.setData(
      ClipboardData(
        text:
            'Lihat postingan dari @${widget.post.author?.username ?? "ziesocial"} di Ziesocial!',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        content: Text('Tautan postingan disalin!'),
      ),
    );
  }

  Future<void> _showDeleteConfirmDialog(BuildContext context) async {
    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;

    final confirmed = await showZiesocialDeletePostDialog(context);
    if (!confirmed || !context.mounted) return;

    final success = await context.read<PostViewModel>().deletePost(
          postId: widget.post.id,
          userId: userId,
        );

    if (success && context.mounted) {
      context.read<ProfileViewModel>().removeDeletedPost(widget.post.id);
    }

    if (context.mounted) {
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

  @override
  Widget build(BuildContext context) {
    final author = widget.post.author;
    final currentUserId = context.watch<LoginViewModel>().user?.id;
    final isSaved = context.watch<PostViewModel>().isSaved(widget.post.id);
    final isAuthor = currentUserId != null &&
        currentUserId.isNotEmpty &&
        author?.id == currentUserId;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Kartu (sesuai PDF hal 1 & 6)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    if (author?.id != null && author!.id.isNotEmpty) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileView(userId: author.id),
                        ),
                      );
                    }
                  },
                  child: ZiesocialAvatar(
                    name: author?.name.isNotEmpty == true
                        ? author!.name
                        : (author?.username ?? '?'),
                    avatar: author?.avatar,
                    radius: 19,
                    fontSize: 14,
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (author?.id != null && author!.id.isNotEmpty) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfileView(userId: author.id),
                          ),
                        );
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          author?.name.isNotEmpty == true
                              ? author!.name
                              : (author?.username ?? 'Anonim'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: AppColors.offWhite,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (author?.username != null &&
                            author!.username.isNotEmpty)
                          Text(
                            '@${author.username}',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (isAuthor)
                  PopupMenuButton<String>(
                    tooltip: 'Opsi postingan',
                    color: const Color(0xFF1B1A23),
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.mutedText,
                      size: 21,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.borderSubtle),
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditPostView(post: widget.post),
                          ),
                        );
                      } else if (value == 'delete') {
                        _showDeleteConfirmDialog(context);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined,
                                size: 18, color: AppColors.purpleLight),
                            Gap(10),
                            Text(
                              'Edit Postingan',
                              style: TextStyle(color: AppColors.offWhite),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded,
                                size: 18, color: AppColors.heartRed),
                            Gap(10),
                            Text(
                              'Hapus Postingan',
                              style: TextStyle(color: AppColors.heartRed),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  IconButton(
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.mutedText,
                      size: 21,
                    ),
                    onPressed: _handleShare,
                  ),
              ],
            ),
          ),

          // Full-width Media Image
          if (widget.post.image != null && widget.post.image!.isNotEmpty)
            GestureDetector(
              onDoubleTap: _triggerDoubleTapLike,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 520),
                    color: Colors.black,
                    child: Image.network(
                      widget.post.imageUrl,
                      fit: BoxFit.cover,
                      headers: const {'ngrok-skip-browser-warning': 'true'},
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          height: 280,
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(
                            color: AppColors.purple,
                            strokeWidth: 2,
                          ),
                        );
                      },
                      errorBuilder: (_, _, _) => Container(
                        height: 220,
                        color: AppColors.elevatedDark,
                        alignment: Alignment.center,
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.image_not_supported_outlined,
                              size: 40,
                              color: AppColors.subtleText,
                            ),
                            Gap(8),
                            Text(
                              'Gagal memuat gambar',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_showHeartAnim)
                    ScaleTransition(
                      scale: _heartScale,
                      child: Icon(
                        Icons.favorite_rounded,
                        color: Colors.white.withValues(alpha: 0.92),
                        size: 92,
                      ),
                    ),
                ],
              ),
            ),

          // Baris Aksi (Like, Komentar, Repost, Share, Simpan)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () => _handleLike(context),
                  style: TextButton.styleFrom(
                    foregroundColor: widget.post.isLiked
                        ? AppColors.heartRed
                        : AppColors.offWhite,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: Icon(
                    widget.post.isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 20,
                  ),
                  label: Text(
                    '${widget.post.likeCount}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      CommentBottomSheet.show(context, widget.post.id),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.offWhite,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 19,
                  ),
                  label: Text(
                    '${widget.post.commentCount}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _handleRepost(context),
                  style: TextButton.styleFrom(
                    foregroundColor: widget.post.isReposted
                        ? AppColors.purpleLight
                        : AppColors.offWhite,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 36),
                  ),
                  icon: const Icon(Icons.repeat_rounded, size: 19),
                  label: Text(
                    '${widget.post.repostCount}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.send_outlined,
                    size: 19,
                    color: AppColors.offWhite,
                  ),
                  onPressed: _handleShare,
                  tooltip: 'Bagikan',
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: isSaved ? AppColors.purpleLight : AppColors.offWhite,
                    size: 21,
                  ),
                  onPressed: _toggleBookmark,
                  tooltip: 'Simpan',
                ),
              ],
            ),
          ),

          if (widget.post.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.offWhite,
                  ),
                  children: [
                    if (author?.username.isNotEmpty == true)
                      TextSpan(
                        text: '${author!.username} ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    TextSpan(text: widget.post.caption),
                  ],
                ),
              ),
            ),

          if (widget.post.commentCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
              child: GestureDetector(
                onTap: () => CommentBottomSheet.show(context, widget.post.id),
                child: Text(
                  'Lihat ${widget.post.commentCount} komentar',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.mutedText,
                  ),
                ),
              ),
            ),

          if (widget.post.createDate != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: Text(
                _formatDate(widget.post.createDate!),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.subtleText,
                ),
              ),
            )
          else
            const Gap(10),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inMinutes < 1) {
        return 'Baru saja';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} menit lalu';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} jam lalu';
      } else if (difference.inDays < 7) {
        return '${difference.inDays} hari lalu';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (_) {
      return dateStr;
    }
  }
}
