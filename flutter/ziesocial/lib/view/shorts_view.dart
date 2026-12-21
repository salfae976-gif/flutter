import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/short_video_model.dart';
import 'package:ziesocial/view/comment_bottom_sheet.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/shorts_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class ShortsView extends StatefulWidget {
  const ShortsView({super.key});

  @override
  State<ShortsView> createState() => _ShortsViewState();
}

class _ShortsViewState extends State<ShortsView> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index, int total) {
    if (index < 0 || index >= total) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08080A),
      body: Consumer<ShortsViewModel>(
        builder: (context, shortsVM, _) {
          if (shortsVM.videos.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.movie_creation_outlined,
                    size: 56,
                    color: AppColors.subtleText,
                  ),
                  Gap(12),
                  Text(
                    'Belum ada Reels video',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 15),
                  ),
                ],
              ),
            );
          }

          final total = shortsVM.videos.length;
          final currentIdx = shortsVM.currentIndex.clamp(0, total - 1);

          return LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 700;

              final pageView = PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: total,
                onPageChanged: (index) => shortsVM.setCurrentIndex(index),
                itemBuilder: (context, index) {
                  final video = shortsVM.videos[index];
                  return _ReelsPlayerCard(
                    video: video,
                    isActive: index == currentIdx,
                  );
                },
              );

              if (!isDesktop) {
                return pageView;
              }

              final cardHeight = (constraints.maxHeight - 36).clamp(420.0, 820.0);
              final cardWidth = (cardHeight * 9 / 16).clamp(300.0, 460.0);

              return Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Vertical rounded Reels card (PDF hal 4)
                    Container(
                      width: cardWidth,
                      height: cardHeight,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.borderSubtle,
                          width: 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: pageView,
                    ),
                    const Gap(20),
                    // Kontrol navigasi vertikal (^ 1/N v) di kanan (PDF hal 4)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ReelNavCircleButton(
                          icon: Icons.keyboard_arrow_up_rounded,
                          enabled: currentIdx > 0,
                          onTap: () => _goToPage(currentIdx - 1, total),
                        ),
                        const Gap(10),
                        Text(
                          '${currentIdx + 1}/$total',
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Gap(10),
                        _ReelNavCircleButton(
                          icon: Icons.keyboard_arrow_down_rounded,
                          enabled: currentIdx < total - 1,
                          onTap: () => _goToPage(currentIdx + 1, total),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ReelNavCircleButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _ReelNavCircleButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF1F1E28),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: enabled ? AppColors.offWhite : AppColors.subtleText,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _ReelsPlayerCard extends StatefulWidget {
  final ShortVideoModel video;
  final bool isActive;

  const _ReelsPlayerCard({
    required this.video,
    required this.isActive,
  });

  @override
  State<_ReelsPlayerCard> createState() => _ReelsPlayerCardState();
}

class _ReelsPlayerCardState extends State<_ReelsPlayerCard> {
  VideoPlayerController? _controller;
  bool _isPlaying = true;
  bool _isReposted = false;
  bool _showPlayPauseIcon = false;
  bool _showHeartAnimation = false;
  Offset _heartPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  void _initializeVideo() {
    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.video.videoUrl),
      )..initialize().then((_) {
          if (mounted) {
            setState(() {});
            if (widget.isActive) {
              _controller?.setLooping(true);
              _controller?.play();
            }
          }
        }).catchError((e) {
          debugPrint('Video error: $e');
        });
    } catch (e) {
      debugPrint('Video controller init error: $e');
    }
  }

  @override
  void didUpdateWidget(covariant _ReelsPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _controller?.play();
        setState(() => _isPlaying = true);
      } else {
        _controller?.pause();
        setState(() => _isPlaying = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() {
      if (_isPlaying) {
        _controller?.pause();
        _isPlaying = false;
      } else {
        _controller?.play();
        _isPlaying = true;
      }
      _showPlayPauseIcon = true;
    });
    Future.delayed(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => _showPlayPauseIcon = false);
    });
  }

  void _handleDoubleTap(TapDownDetails details) {
    final shortsVM = context.read<ShortsViewModel>();
    if (!widget.video.isLiked) {
      shortsVM.toggleLike(widget.video.id);
    }
    setState(() {
      _heartPosition = details.localPosition;
      _showHeartAnimation = true;
    });
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeartAnimation = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final shortsVM = context.watch<ShortsViewModel>();

    return GestureDetector(
      onTap: _togglePlayPause,
      onDoubleTapDown: _handleDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video atau Thumbnail
          if (_controller != null && _controller!.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            )
          else
            Image.network(
              widget.video.thumbnailUrl,
              fit: BoxFit.cover,
              headers: const {'ngrok-skip-browser-warning': 'true'},
              errorBuilder: (_, _, _) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E1633), Color(0xFF09090C)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.movie_creation_outlined,
                    color: AppColors.subtleText,
                    size: 56,
                  ),
                ),
              ),
            ),

          // Gradient overlay gelap di bawah
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 260,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: AppColors.shortsOverlay),
            ),
          ),

          // Badge "Reels" di pojok kiri atas (PDF hal 4)
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.movie_creation_outlined,
                    color: Colors.white,
                    size: 15,
                  ),
                  Gap(6),
                  Text(
                    'Reels',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Indikator Play/Pause Tengah
          if (_showPlayPauseIcon)
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isPlaying ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  size: 44,
                  color: Colors.white,
                ),
              ),
            ),

          // Double tap heart
          if (_showHeartAnimation)
            Positioned(
              left: _heartPosition.dx - 40,
              top: _heartPosition.dy - 40,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.3, end: 1.2),
                duration: const Duration(milliseconds: 450),
                curve: Curves.elasticOut,
                builder: (_, scale, _) => Transform.scale(
                  scale: scale,
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Info Kreator & Caption di Kiri Bawah (PDF hal 4)
          Positioned(
            left: 16,
            bottom: 20,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileView(
                          userId: widget.video.creatorId.toString(),
                        ),
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ZiesocialAvatar(
                        name: widget.video.creatorName.isNotEmpty
                            ? widget.video.creatorName
                            : widget.video.creatorUsername,
                        avatar: widget.video.creatorAvatar,
                        radius: 15,
                        fontSize: 11,
                      ),
                      const Gap(9),
                      Flexible(
                        child: Text(
                          '@${widget.video.creatorUsername}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Gap(8),
                Text(
                  widget.video.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.35,
                    shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                  ),
                ),
              ],
            ),
          ),

          // Kolom Aksi Kanan (Heart, Comment, Repost, Bagikan, Simpan) — PDF hal 4
          Positioned(
            right: 12,
            bottom: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildActionItem(
                  icon: widget.video.isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: widget.video.isLiked
                      ? AppColors.heartRed
                      : Colors.white,
                  label: _formatCount(widget.video.likesCount),
                  onTap: () => shortsVM.toggleLike(widget.video.id),
                ),
                const Gap(14),
                _buildActionItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  color: Colors.white,
                  label: _formatCount(widget.video.commentsCount),
                  onTap: () => CommentBottomSheet.show(context, widget.video.id),
                ),
                const Gap(14),
                _buildActionItem(
                  icon: Icons.repeat_rounded,
                  color: _isReposted ? AppColors.purpleLight : Colors.white,
                  label: _isReposted ? '1' : '0',
                  onTap: () => setState(() => _isReposted = !_isReposted),
                ),
                const Gap(14),
                _buildActionItem(
                  icon: Icons.send_rounded,
                  color: Colors.white,
                  label: 'Bagikan',
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                            'Tonton Reels dari @${widget.video.creatorUsername} di Ziesocial!',
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        duration: Duration(seconds: 2),
                        content: Text('Tautan Reels berhasil disalin!'),
                      ),
                    );
                  },
                ),
                const Gap(14),
                _buildActionItem(
                  icon: widget.video.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: widget.video.isBookmarked
                      ? AppColors.purpleLight
                      : Colors.white,
                  label: 'Simpan',
                  onTap: () => shortsVM.toggleBookmark(widget.video.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 25,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
          ),
          const Gap(3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '$count';
  }
}
