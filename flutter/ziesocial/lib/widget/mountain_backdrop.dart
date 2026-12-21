import 'package:flutter/material.dart';
import 'package:ziesocial/core/app_colors.dart';

/// Alias kompatibel agar semua layar tetap bekerja bersih.
typedef SereneBanner = MountainBanner;
typedef NoirBanner = MountainBanner;
typedef RacingBanner = MountainBanner;
typedef CurugBanner = MountainBanner;
typedef OceanBanner = MountainBanner;

/// Kanvas biru lembut minimalis (sangat tenang, bersih, dan tidak ramai).
class MountainBanner extends StatelessWidget {
  final double height;
  final Widget? child;
  final bool showSunrise;
  final BorderRadius? borderRadius;

  const MountainBanner({
    super.key,
    this.height = 160,
    this.child,
    this.showSunrise = true,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final content = SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.curugSkyGradient,
            ),
          ),
          CustomPaint(
            painter: SereneBluePainter(showGlow: showSunrise),
          ),
          ?child,
        ],
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }
}

class SereneBluePainter extends CustomPainter {
  final bool showGlow;

  const SereneBluePainter({this.showGlow = true});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Lengkungan awan biru pastel sangat lembut di kanan atas
    if (showGlow) {
      final softOrb = Paint()
        ..color = AppColors.softSky.withValues(alpha: 0.14);
      canvas.drawCircle(Offset(w * 0.88, h * 0.20), h * 0.62, softOrb);
    }

    // 2. Satu lengkungan gelombang minimalis di bawah agar tetap rapi & tidak ramai
    final wave = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.5, h * 0.96, w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant SereneBluePainter oldDelegate) {
    return oldDelegate.showGlow != showGlow;
  }
}
