import 'package:flutter/material.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';

/// Avatar lingkaran gelap-ungu khas Ziesocial (sesuai referensi PDF).
class ZiesocialAvatar extends StatelessWidget {
  final String name;
  final String? avatar;
  final double radius;
  final bool showRing;
  final double ringWidth;
  final Color? ringColor;
  final double? fontSize;

  const ZiesocialAvatar({
    super.key,
    required this.name,
    this.avatar,
    this.radius = 20,
    this.showRing = false,
    this.ringWidth = 1.8,
    this.ringColor,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        (avatar != null && avatar!.isNotEmpty) ? ApiConstants.getImageUrl(avatar) : '';
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    final circle = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.avatarBg,
      backgroundImage: imageUrl.isNotEmpty
          ? NetworkImage(
              imageUrl,
              headers: const {'ngrok-skip-browser-warning': 'true'},
            )
          : null,
      child: imageUrl.isEmpty
          ? Text(
              initial,
              style: TextStyle(
                color: AppColors.avatarText,
                fontWeight: FontWeight.w700,
                fontSize: fontSize ?? (radius * 0.72).clamp(11.0, 34.0),
              ),
            )
          : null,
    );

    if (!showRing) return circle;

    return Container(
      padding: EdgeInsets.all(ringWidth + 1.2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor ?? AppColors.purple,
          width: ringWidth,
        ),
      ),
      child: circle,
    );
  }
}

/// Logo persegi ungu membulat dengan huruf "Z" (sesuai sidebar & header PDF).
class ZiesocialLogoBadge extends StatelessWidget {
  final double size;
  final double borderRadius;

  const ZiesocialLogoBadge({
    super.key,
    this.size = 34,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Text(
        'Z',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.56,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );
  }
}

/// Dialog konfirmasi hapus postingan persis seperti PDF halaman 1.
Future<bool> showZiesocialDeletePostDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.68),
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: const Color(0xFF18171F),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF282536)),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 18, 16),
        title: const Text(
          'Hapus Postingan',
          style: TextStyle(
            color: AppColors.offWhite,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Apakah Anda yakin ingin menghapus postingan ini? Tindakan ini tidak dapat dibatalkan.',
          style: TextStyle(
            color: AppColors.offWhite,
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Batal',
              style: TextStyle(
                color: AppColors.purpleLight,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: AppColors.heartRed,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      );
    },
  );
  return result == true;
}
