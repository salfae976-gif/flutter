import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';

class SavedPostsView extends StatelessWidget {
  const SavedPostsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Consumer<PostViewModel>(
        builder: (context, postVM, _) {
          final saved = postVM.savedPosts;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tersimpan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.offWhite,
                  ),
                ),
                const Gap(16),
                Expanded(
                  child: saved.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.bookmark_border_rounded,
                                size: 48,
                                color: AppColors.subtleText,
                              ),
                              Gap(10),
                              Text(
                                'Belum ada postingan tersimpan',
                                style: TextStyle(
                                  color: AppColors.offWhite,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              Gap(4),
                              Text(
                                'Ketuk ikon bookmark pada postingan untuk menyimpannya di sini.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            final cols = constraints.maxWidth >= 900
                                ? 4
                                : (constraints.maxWidth >= 600 ? 3 : 2);
                            return GridView.builder(
                              itemCount: saved.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemBuilder: (context, index) {
                                final post = saved[index];
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      if (post.image != null &&
                                          post.image!.isNotEmpty)
                                        Image.network(
                                          post.imageUrl,
                                          fit: BoxFit.cover,
                                          headers: const {
                                            'ngrok-skip-browser-warning': 'true',
                                          },
                                          errorBuilder: (_, _, _) => Container(
                                            color: AppColors.cardDark,
                                            child: const Icon(
                                              Icons.broken_image_outlined,
                                              color: AppColors.subtleText,
                                            ),
                                          ),
                                        )
                                      else
                                        Container(
                                          color: AppColors.cardDark,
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
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: GestureDetector(
                                          onTap: () => postVM.toggleSave(post.id),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.65),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.bookmark_rounded,
                                              size: 16,
                                              color: AppColors.purpleLight,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
