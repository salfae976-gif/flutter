import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/comment_model.dart';
import 'package:ziesocial/viewmodel/comment_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';

class CommentBottomSheet extends StatefulWidget {
  final String postId;

  const CommentBottomSheet({super.key, required this.postId});

  static void show(BuildContext context, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentBottomSheet(postId: postId),
    );
  }

  @override
  State<CommentBottomSheet> createState() => _CommentBottomSheetState();
}

class _CommentBottomSheetState extends State<CommentBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommentViewModel>().fetchComments(widget.postId);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu untuk berkomentar.'),
        ),
      );
      return;
    }

    _commentController.clear();
    FocusScope.of(context).unfocus();

    final success = await context.read<CommentViewModel>().addComment(
          postId: widget.postId,
          userId: userId,
          text: text,
        );

    if (success && mounted) {
      context.read<PostViewModel>().incrementCommentCount(widget.postId);

      // Scroll ke komentar terbaru di bagian bawah
      Future.delayed(const Duration(milliseconds: 200), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<LoginViewModel>().user;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.carbonSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(
          top: BorderSide(color: AppColors.borderDark, width: 1.2),
        ),
      ),
      child: Column(
        children: [
          // Drag handle & Header
          const Gap(10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderDark,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Komentar',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepSlate,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close,
                      size: 20, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 18,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderDark),

          // Daftar Komentar
          Expanded(
            child: Consumer<CommentViewModel>(
              builder: (context, vm, child) {
                if (vm.isLoading && vm.comments.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (vm.errorMessage != null && vm.comments.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.redAccent,
                            size: 40,
                          ),
                          const Gap(8),
                          Text(
                            vm.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14),
                          ),
                          const Gap(12),
                          ElevatedButton(
                            onPressed: () =>
                                vm.fetchComments(widget.postId),
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (vm.comments.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 48,
                          color: Colors.grey.shade400,
                        ),
                        const Gap(12),
                        Text(
                          'Belum ada komentar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const Gap(4),
                        Text(
                          'Jadilah yang pertama berkomentar!',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: vm.comments.length,
                  separatorBuilder: (_, __) => const Gap(16),
                  itemBuilder: (context, index) {
                    final comment = vm.comments[index];
                    return _CommentItem(
                      comment: comment,
                      postId: widget.postId,
                    );
                  },
                );
              },
            ),
          ),

          // Bottom Input Bar
          Container(
            padding: EdgeInsets.fromLTRB(16, 10, 12, 10 + keyboardHeight),
            decoration: const BoxDecoration(
              color: AppColors.obsidianBg,
              border: Border(
                top: BorderSide(color: AppColors.borderDark),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Avatar user
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.elevatedSurface,
                  child: Text(
                    currentUser != null && currentUser.name.isNotEmpty
                        ? currentUser.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.noirGoldSoft,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Gap(12),

                // Form Tulis Komentar
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    minLines: 1,
                    maxLines: 3,
                    style: const TextStyle(
                        color: AppColors.deepSlate, fontSize: 14),
                    cursorColor: AppColors.sereneBlue,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitComment(),
                    decoration: InputDecoration(
                      hintText: 'Tambahkan komentar...',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textLight,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide:
                            const BorderSide(color: AppColors.mistBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide:
                            const BorderSide(color: AppColors.mistBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide:
                            const BorderSide(color: AppColors.sereneBlue),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      filled: true,
                      fillColor: AppColors.powderBg,
                    ),
                  ),
                ),
                const Gap(8),

                // Tombol Kirim
                Consumer<CommentViewModel>(
                  builder: (context, vm, child) {
                    if (vm.isSending) {
                      return const Padding(
                        padding: EdgeInsets.all(10.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.noirGold,
                          ),
                        ),
                      );
                    }

                    return IconButton(
                      icon: const Icon(
                        Icons.send_rounded,
                        color: AppColors.noirGoldSoft,
                      ),
                      onPressed: _submitComment,
                      splashRadius: 20,
                      tooltip: 'Kirim Komentar',
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentItem extends StatelessWidget {
  final CommentModel comment;
  final String postId;

  const _CommentItem({
    required this.comment,
    required this.postId,
  });

  void _showDeleteDialog(BuildContext context) {
    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Hapus Komentar?'),
          content: const Text(
            'Apakah Anda yakin ingin menghapus komentar ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () async {
                Navigator.pop(dialogContext);

                final success =
                    await context.read<CommentViewModel>().deleteComment(
                          commentId: comment.id,
                          userId: userId,
                        );

                if (success && context.mounted) {
                  context.read<PostViewModel>().decrementCommentCount(postId);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Komentar berhasil dihapus.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final author = comment.author;
    final theme = Theme.of(context);
    final currentUserId = context.watch<LoginViewModel>().user?.id;
    final isCommentAuthor = currentUserId != null &&
        currentUserId.isNotEmpty &&
        author?.id == currentUserId;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
          backgroundImage: author?.avatar != null && author!.avatar!.isNotEmpty
              ? NetworkImage(
                  author.avatarUrl,
                  headers: const {
                    'ngrok-skip-browser-warning': 'true',
                  },
                )
              : null,
          child: author?.avatar == null || author!.avatar!.isEmpty
              ? Text(
                  author != null && author.name.isNotEmpty
                      ? author.name[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: theme.colorScheme.primary,
                  ),
                )
              : null,
        ),
        const Gap(10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    author?.name.isNotEmpty == true
                        ? author!.name
                        : (author?.username ?? 'Anonim'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const Gap(6),
                  if (comment.createDate != null)
                    Text(
                      _formatDate(comment.createDate!),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                ],
              ),
              const Gap(3),
              Text(
                comment.text,
                style: const TextStyle(fontSize: 13, height: 1.35),
              ),
            ],
          ),
        ),
        if (isCommentAuthor)
          IconButton(
            icon: Icon(
              Icons.delete_outline,
              size: 18,
              color: Colors.grey.shade400,
            ),
            splashRadius: 16,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            tooltip: 'Hapus Komentar',
            onPressed: () => _showDeleteDialog(context),
          ),
      ],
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
        return '${difference.inMinutes}m';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}j';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}h';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (_) {
      return dateStr;
    }
  }
}

