import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/post_model.dart';
import 'package:ziesocial/view/comment_bottom_sheet.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class ExploreView extends StatefulWidget {
  const ExploreView({super.key});

  @override
  State<ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<ExploreView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedCategory = 'Untuk Anda';
  bool _isLoading = true;
  bool _isSearching = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _creators = [];
  List<PostModel> _explorePosts = [];

  List<Map<String, dynamic>> _searchUsers = [];
  List<PostModel> _searchPosts = [];

  final List<String> _categories = [
    'Untuk Anda',
    '#design',
    '#travel',
    '#foto',
    '#ujian',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExploreData();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadExploreData() async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      String? keyword;
      if (_selectedCategory.startsWith('#')) {
        keyword = _selectedCategory.substring(1);
      }

      final postUrl = StringBuffer('${ApiConstants.readPosts}?user_id=$userId');
      if (keyword != null && keyword.isNotEmpty) {
        postUrl.write('&query=${Uri.encodeQueryComponent(keyword)}');
      }

      final results = await Future.wait([
        loginVM.apiClient.get('${ApiConstants.searchUsers}?user_id=$userId'),
        loginVM.apiClient.get(postUrl.toString()),
      ]);

      final rawUsers = (results[0]['data'] as List?) ?? [];
      final rawPosts = (results[1]['data'] as List?) ?? [];

      if (!mounted) return;
      setState(() {
        _creators = rawUsers
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _explorePosts = rawPosts
            .map((e) => PostModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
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

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchUsers = [];
        _searchPosts = [];
      });
      return;
    }

    setState(() => _isSearching = true);
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _performSearch(trimmed);
    });
  }

  Future<void> _performSearch(String query) async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) return;

    try {
      final encoded = Uri.encodeQueryComponent(query);
      final results = await Future.wait([
        loginVM.apiClient
            .get('${ApiConstants.searchUsers}?user_id=$userId&query=$encoded'),
        loginVM.apiClient
            .get('${ApiConstants.readPosts}?user_id=$userId&query=$encoded'),
      ]);

      final rawUsers = (results[0]['data'] as List?) ?? [];
      final rawPosts = (results[1]['data'] as List?) ?? [];

      if (!mounted) return;
      setState(() {
        _searchUsers = rawUsers
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _searchPosts = rawPosts
            .map((e) => PostModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSearching = false);
    }
  }

  Future<void> _toggleFollowUser(Map<String, dynamic> user) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final targetId = user['id'].toString();
    final result = await context.read<ProfileViewModel>().toggleFollow(
          targetUserId: targetId,
          currentUserId: currentUserId,
        );
    if (!mounted || result == null) return;

    setState(() {
      user['is_following'] = result;
      for (final c in _creators) {
        if (c['id'].toString() == targetId) c['is_following'] = result;
      }
      for (final s in _searchUsers) {
        if (s['id'].toString() == targetId) s['is_following'] = result;
      }
    });

    context.read<PostViewModel>().fetchPosts(userId: currentUserId);
  }

  void _showPostDetailDialog(PostModel post) {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    PostModel currentPost = post;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isSaved =
                context.read<PostViewModel>().isSaved(currentPost.id);
            return Dialog(
              backgroundColor: const Color(0xFF18171F),
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        dense: true,
                        onTap: () {
                          if (currentPost.author?.id != null &&
                              currentPost.author!.id.isNotEmpty) {
                            Navigator.pop(dialogCtx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProfileView(userId: currentPost.author!.id),
                              ),
                            );
                          }
                        },
                        leading: ZiesocialAvatar(
                          name: currentPost.author?.name ?? '?',
                          avatar: currentPost.author?.avatar,
                          radius: 17,
                          fontSize: 12,
                        ),
                        title: Text(
                          currentPost.author?.name ?? 'Pengguna',
                          style: const TextStyle(
                            color: AppColors.offWhite,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          '@${currentPost.author?.username ?? ''}',
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: AppColors.mutedText, size: 20),
                          onPressed: () => Navigator.pop(dialogCtx),
                        ),
                      ),
                      if (currentPost.image != null &&
                          currentPost.image!.isNotEmpty)
                        Image.network(
                          currentPost.imageUrl,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          headers: const {'ngrok-skip-browser-warning': 'true'},
                          errorBuilder: (_, _, _) => Container(
                            height: 180,
                            color: AppColors.elevatedDark,
                            child: const Center(
                              child: Icon(Icons.broken_image_outlined,
                                  color: AppColors.subtleText, size: 38),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    currentPost.isLiked
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: currentPost.isLiked
                                        ? AppColors.heartRed
                                        : AppColors.offWhite,
                                  ),
                                  onPressed: () async {
                                    if (currentUserId == null) return;
                                    await context
                                        .read<PostViewModel>()
                                        .toggleLike(
                                          postId: currentPost.id,
                                          userId: currentUserId,
                                        );
                                    setDialogState(() {
                                      final liked = !currentPost.isLiked;
                                      currentPost = currentPost.copyWith(
                                        isLiked: liked,
                                        likeCount: liked
                                            ? currentPost.likeCount + 1
                                            : (currentPost.likeCount > 0
                                                ? currentPost.likeCount - 1
                                                : 0),
                                      );
                                    });
                                  },
                                ),
                                Text(
                                  '${currentPost.likeCount}',
                                  style: const TextStyle(
                                      color: AppColors.offWhite,
                                      fontWeight: FontWeight.w600),
                                ),
                                const Gap(12),
                                IconButton(
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: AppColors.offWhite,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    Navigator.pop(dialogCtx);
                                    CommentBottomSheet.show(
                                        context, currentPost.id);
                                  },
                                ),
                                Text(
                                  '${currentPost.commentCount}',
                                  style: const TextStyle(
                                      color: AppColors.offWhite,
                                      fontWeight: FontWeight.w600),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: Icon(
                                    isSaved
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    color: isSaved
                                        ? AppColors.purpleLight
                                        : AppColors.offWhite,
                                  ),
                                  onPressed: () {
                                    context
                                        .read<PostViewModel>()
                                        .toggleSave(currentPost.id);
                                    setDialogState(() {});
                                  },
                                ),
                              ],
                            ),
                            if (currentPost.caption.isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Text(
                                  currentPost.caption,
                                  style: const TextStyle(
                                    color: AppColors.offWhite,
                                    fontSize: 13.5,
                                    height: 1.4,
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isQueryActive = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search bar full-width rounded pill (PDF hal 2 & 10)
              Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(
                    color: AppColors.offWhite,
                    fontSize: 13.5,
                  ),
                  cursorColor: AppColors.purpleLight,
                  decoration: InputDecoration(
                    hintText: 'Cari orang, username, atau caption...',
                    hintStyle: const TextStyle(
                      color: AppColors.subtleText,
                      fontSize: 13.5,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.subtleText,
                      size: 20,
                    ),
                    suffixIcon: isQueryActive
                        ? IconButton(
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.mutedText,
                              size: 18,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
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
              const Gap(14),
              Expanded(
                child: isQueryActive
                    ? _buildSearchResults()
                    : _buildExploreBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.purple),
      );
    }

    if (_searchUsers.isEmpty && _searchPosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off_rounded,
                size: 48, color: AppColors.subtleText),
            const Gap(10),
            Text(
              'Tidak ditemukan hasil untuk "${_searchController.text.trim()}"',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (_searchUsers.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _searchUsers.map((u) => _buildUserChip(u)).toList(),
          ),
          const Gap(16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchUsers.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: AppColors.borderSubtle),
              itemBuilder: (context, index) {
                final u = _searchUsers[index];
                final isFollowing = u['is_following'] == true;
                return ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProfileView(userId: u['id'].toString()),
                      ),
                    );
                  },
                  leading: ZiesocialAvatar(
                    name: u['name']?.toString() ?? '?',
                    avatar: u['avatar']?.toString(),
                    radius: 20,
                  ),
                  title: Text(
                    u['name']?.toString() ?? '',
                    style: const TextStyle(
                      color: AppColors.offWhite,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '@${u['username'] ?? ''}',
                    style: const TextStyle(
                        color: AppColors.mutedText, fontSize: 12),
                  ),
                  trailing: GestureDetector(
                    onTap: () => _toggleFollowUser(u),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: isFollowing
                            ? const Color(0xFF22212B)
                            : AppColors.purple,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        isFollowing ? 'Mengikuti' : 'Ikuti',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Gap(20),
        ],
        if (_searchPosts.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 4
                  : (constraints.maxWidth >= 600 ? 3 : 2);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _searchPosts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, index) =>
                    _buildCleanTile(_searchPosts[index]),
              );
            },
          ),
      ],
    );
  }

  Widget _buildExploreBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.purple),
      );
    }

    if (_errorMessage != null && _explorePosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 46, color: AppColors.purpleLight),
            const Gap(10),
            Text(_errorMessage!,
                style: const TextStyle(color: AppColors.mutedText)),
            const Gap(12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                foregroundColor: Colors.white,
              ),
              onPressed: _loadExploreData,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.purple,
      backgroundColor: AppColors.cardDark,
      onRefresh: _loadExploreData,
      child: CustomScrollView(
        slivers: [
          // User Pill Chips row (PDF hal 2 & 10)
          if (_creators.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _creators.length,
                  separatorBuilder: (_, _) => const Gap(8),
                  itemBuilder: (context, index) =>
                      _buildUserChip(_creators[index]),
                ),
              ),
            ),

          if (_creators.isNotEmpty)
            const SliverToBoxAdapter(child: Gap(16)),

          // Category Filter Chips (Untuk Anda, #design, #travel, #foto, #ujian)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const Gap(8),
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  final isSelected = cat == _selectedCategory;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedCategory = cat);
                      _loadExploreData();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppColors.primaryGradient : null,
                        color: isSelected ? null : const Color(0xFF17161E),
                        borderRadius: BorderRadius.circular(18),
                        border: isSelected
                            ? null
                            : Border.all(color: const Color(0xFF282636)),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.offWhite,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: Gap(18)),

          // Media Grid (PDF hal 2 & 10)
          if (_explorePosts.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 56),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.explore_outlined,
                          size: 46, color: AppColors.subtleText),
                      Gap(10),
                      Text(
                        'Belum ada postingan di kategori ini',
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverLayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.crossAxisExtent >= 1000
                    ? 4
                    : (constraints.crossAxisExtent >= 640 ? 3 : 2);
                return SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildCleanTile(_explorePosts[index]),
                    childCount: _explorePosts.length,
                  ),
                );
              },
            ),

          const SliverToBoxAdapter(child: Gap(28)),
        ],
      ),
    );
  }

  Widget _buildUserChip(Map<String, dynamic> creator) {
    final username =
        creator['username']?.toString().isNotEmpty == true
            ? creator['username'].toString()
            : (creator['name']?.toString() ?? 'user');
    final avatar = creator['avatar']?.toString();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileView(userId: creator['id'].toString()),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
        decoration: BoxDecoration(
          color: const Color(0xFF141319),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF252333)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZiesocialAvatar(
              name: creator['name']?.toString() ?? username,
              avatar: avatar,
              radius: 11,
              fontSize: 9.5,
            ),
            const Gap(7),
            Text(
              username,
              style: const TextStyle(
                color: AppColors.offWhite,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCleanTile(PostModel post) {
    return GestureDetector(
      onTap: () => _showPostDetailDialog(post),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          color: AppColors.cardDark,
          child: (post.image != null && post.image!.isNotEmpty)
              ? Image.network(
                  post.imageUrl,
                  fit: BoxFit.cover,
                  headers: const {'ngrok-skip-browser-warning': 'true'},
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.elevatedDark,
                    child: const Center(
                      child: Icon(Icons.broken_image_outlined,
                          color: AppColors.subtleText, size: 32),
                    ),
                  ),
                )
              : Container(
                  color: AppColors.elevatedDark,
                  padding: const EdgeInsets.all(14),
                  alignment: Alignment.center,
                  child: Text(
                    post.caption.isNotEmpty ? post.caption : 'Postingan',
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.offWhite,
                      fontSize: 12.5,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
