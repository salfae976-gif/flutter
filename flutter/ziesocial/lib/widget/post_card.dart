import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/post_model.dart';

class PostCard extends StatelessWidget {
  final PostModel post;

  const PostCard({
    super.key,
    required this.post,
  });

  String _formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(rawDate);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final author = post.author;
    final displayName = author?.name.isNotEmpty == true
        ? author!.name
        : (author?.username.isNotEmpty == true ? author!.username : 'Pengguna');
    final username =
        author?.username.isNotEmpty == true ? '@${author!.username}' : '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: AppColors.obsidianCardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderDark),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.elevatedSurface,
                  backgroundImage: (author?.avatar != null &&
                          author!.avatar!.isNotEmpty)
                      ? NetworkImage(author.avatar!, headers: const {
                          'ngrok-skip-browser-warning': 'true',
                        })
                      : null,
                  child: (author?.avatar == null || author!.avatar!.isEmpty)
                      ? Text(
                          displayName.isNotEmpty
                              ? displayName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.noirGoldSoft,
                          ),
                        )
                      : null,
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.deepSlate,
                        ),
                      ),
                      if (username.isNotEmpty || post.createDate != null)
                        Text(
                          [
                            if (username.isNotEmpty) username,
                            if (post.createDate != null)
                              _formatDate(post.createDate),
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.more_vert, size: 20),
                  onPressed: () {},
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          if (post.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Text(
                post.caption,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppColors.deepSlate,
                ),
              ),
            ),
          const Gap(8),
          if (post.image != null && post.image!.trim().isNotEmpty) ...[
            Image.network(
              post.image!,
              width: double.infinity,
              fit: BoxFit.cover,
              headers: const {'ngrok-skip-browser-warning': 'true'},
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  height: 200,
                  color: AppColors.elevatedSurface,
                  child: const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.noirGold,
                    ),
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 120,
                  color: AppColors.elevatedSurface,
                  child: const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image,
                            color: AppColors.textLight, size: 36),
                        Gap(4),
                        Text(
                          'Gagal memuat gambar',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
          const Divider(height: 1, color: AppColors.borderDark),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.favorite_border, size: 20),
                  label: Text('${post.likeCount}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.deepSlate,
                  ),
                ),
                const Gap(8),
                TextButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: Text('${post.commentCount}'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.deepSlate,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.share_outlined, size: 20),
                  color: AppColors.textSecondary,
                  tooltip: 'Bagikan',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
