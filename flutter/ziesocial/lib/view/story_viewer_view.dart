import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/story_model.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class StoryViewerView extends StatefulWidget {
  final UserStory userStory;

  const StoryViewerView({
    super.key,
    required this.userStory,
  });

  @override
  State<StoryViewerView> createState() => _StoryViewerViewState();
}

class _StoryViewerViewState extends State<StoryViewerView>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animController;
  final TextEditingController _replyController = TextEditingController();
  bool _isPaused = false;
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextStory();
      }
    });

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _replyController.dispose();
    super.dispose();
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _animController.stop();
      } else {
        _animController.forward();
      }
    });
  }

  void _nextStory() {
    if (_currentIndex < widget.userStory.stories.length - 1) {
      setState(() {
        _currentIndex++;
        _isLiked = false;
        _isPaused = false;
      });
      _animController.reset();
      _animController.forward();
    } else {
      Navigator.pop(context);
    }
  }

  void _prevStory() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _isLiked = false;
        _isPaused = false;
      });
      _animController.reset();
      _animController.forward();
    }
  }

  String _formatRelative(DateTime ts) {
    final diff = DateTime.now().difference(ts);
    if (diff.inMinutes < 1) return 'baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}j';
    return '${diff.inDays}h';
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.userStory.stories[_currentIndex];

    final storyContent = GestureDetector(
      onTapUp: (details) {
        final w = MediaQuery.of(context).size.width;
        if (details.localPosition.dx < w * 0.28) {
          _prevStory();
        } else {
          _nextStory();
        }
      },
      onLongPressStart: (_) => _animController.stop(),
      onLongPressEnd: (_) {
        if (!_isPaused) _animController.forward();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Media Cerita
          if (story.mediaUrl.startsWith('http://') ||
              story.mediaUrl.startsWith('https://'))
            Image.network(
              story.mediaUrl,
              fit: BoxFit.cover,
              headers: const {'ngrok-skip-browser-warning': 'true'},
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return Container(
                  color: AppColors.cardDark,
                  child: const Center(
                    child: CircularProgressIndicator(color: AppColors.purple),
                  ),
                );
              },
              errorBuilder: (_, _, _) => Container(
                color: AppColors.cardDark,
                child: const Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: Colors.white54, size: 54),
                ),
              ),
            )
          else
            Image.file(
              File(story.mediaUrl),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppColors.cardDark,
                child: const Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: Colors.white54, size: 54),
                ),
              ),
            ),

          // Top Gradient & Header (PDF hal 5)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 16, 10, 26),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black87, Colors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Segmented progress bar
                    Row(
                      children: List.generate(
                        widget.userStory.stories.length,
                        (index) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: _buildProgressBar(index),
                          ),
                        ),
                      ),
                    ),
                    const Gap(12),
                    Row(
                      children: [
                        ZiesocialAvatar(
                          name: widget.userStory.name,
                          avatar: widget.userStory.avatar,
                          radius: 17,
                          fontSize: 13,
                        ),
                        const Gap(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.userStory.username.isNotEmpty
                                    ? widget.userStory.username
                                    : widget.userStory.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                _formatRelative(story.timestamp),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _isPaused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          onPressed: _togglePause,
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Caption, Tags & Quick Reply
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 24, 14, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black87],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (story.taggedUsers.isNotEmpty) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: story.taggedUsers.map((tagged) {
                          return GestureDetector(
                            onTap: () async {
                              _animController.stop();
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProfileView(userId: tagged.id),
                                ),
                              );
                              if (mounted && !_isPaused) {
                                _animController.forward();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.purple.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '@${tagged.username}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const Gap(8),
                    ],
                    if (story.caption != null && story.caption!.isNotEmpty) ...[
                      Text(
                        story.caption!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 4),
                          ],
                        ),
                      ),
                      const Gap(12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                              ),
                            ),
                            child: TextField(
                              controller: _replyController,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                              decoration: const InputDecoration(
                                hintText: 'Kirim balasan...',
                                hintStyle: TextStyle(
                                    color: Colors.white60, fontSize: 13),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 10),
                              ),
                            ),
                          ),
                        ),
                        const Gap(8),
                        IconButton(
                          onPressed: () =>
                              setState(() => _isLiked = !_isLiked),
                          icon: Icon(
                            _isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: _isLiked ? AppColors.heartRed : Colors.white,
                            size: 24,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            if (_replyController.text.trim().isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Balasan cerita terkirim!'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                              _replyController.clear();
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: const BoxDecoration(
                              color: AppColors.purple,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.send_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 700;
          if (!isDesktop) return storyContent;

          final cardHeight = (constraints.maxHeight - 40).clamp(420.0, 820.0);
          final cardWidth = (cardHeight * 9 / 16).clamp(300.0, 440.0);

          return Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Panah kiri (<) di luar kartu (PDF hal 5)
                _StoryChevronButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: _prevStory,
                ),
                const Gap(20),
                Container(
                  width: cardWidth,
                  height: cardHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF262432),
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: storyContent,
                ),
                const Gap(20),
                // Panah kanan (>) di luar kartu (PDF hal 5)
                _StoryChevronButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: _nextStory,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar(int index) {
    if (index < _currentIndex) {
      return Container(
        height: 2.5,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    } else if (index == _currentIndex) {
      return AnimatedBuilder(
        animation: _animController,
        builder: (_, _) => ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: _animController.value,
            backgroundColor: Colors.white30,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            minHeight: 2.5,
          ),
        ),
      );
    }
    return Container(
      height: 2.5,
      decoration: BoxDecoration(
        color: Colors.white30,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _StoryChevronButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StoryChevronButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF25242E),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}
