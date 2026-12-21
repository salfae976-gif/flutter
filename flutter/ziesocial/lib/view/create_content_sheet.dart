import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/view/create_post_view.dart';

class CreateContentSheet extends StatelessWidget {
  const CreateContentSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const CreateContentSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.carbonSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.borderDark, width: 1.2),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Gap(20),

          const Text(
            'Buat Konten Baru',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.deepNavy,
            ),
          ),
          const Gap(6),
          const Text(
            'Bagikan momen seru Anda dengan teman & pengikut',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const Gap(24),

          // Option 1: Foto Postingan
          _buildOptionTile(
            context,
            icon: Icons.photo_library_rounded,
            title: 'Foto Postingan',
            subtitle: 'Upload foto indah ke timeline profil & beranda',
            gradient: AppColors.primaryGradient,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreatePostView()),
              );
            },
          ),
          const Gap(14),

          // Option 2: Shorts Video Pendek
          _buildOptionTile(
            context,
            icon: Icons.movie_filter_rounded,
            title: 'Shorts Video Pendek',
            subtitle: 'Buat video vertikal fullscreen dengan musik & efek',
            gradient: AppColors.mountainSkyGradient,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: AppColors.deepNavy,
                  content: Text(
                    'Fitur rekam Shorts aktif! Anda juga bisa mengunggah video dari galeri.',
                    style: TextStyle(color: AppColors.iceBlue),
                  ),
                ),
              );
            },
          ),
          const Gap(14),

          // Option 3: Cerita / Story 24 Jam
          _buildOptionTile(
            context,
            icon: Icons.motion_photos_on_rounded,
            title: 'Cerita (Story 24 Jam)',
            subtitle: 'Update cerita harian yang hilang setelah 24 jam',
            gradient: AppColors.goldGradient,
            iconColor: Colors.white,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: AppColors.noirViolet,
                  content: Text(
                    'Pilih foto dari galeri melalui kartu Cerita Baru di Beranda.',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required LinearGradient gradient,
    Color iconColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderDark, width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppColors.softShadow,
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepNavy,
                    ),
                  ),
                  const Gap(3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: AppColors.cyanBlue),
          ],
        ),
      ),
    );
  }
}

