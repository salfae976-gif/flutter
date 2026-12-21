import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/chat_message_model.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:gap/gap.dart';

class ChatRoomView extends StatefulWidget {
  final int conversationId;
  final int otherUserId;
  final String otherName;
  final String? otherAvatar;
  final bool isOnline;

  const ChatRoomView({
    super.key,
    required this.conversationId,
    required this.otherUserId,
    required this.otherName,
    this.otherAvatar,
    this.isOnline = false,
  });

  @override
  State<ChatRoomView> createState() => _ChatRoomViewState();
}

class _ChatRoomViewState extends State<ChatRoomView> with WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  Timer? _realtimeSyncTimer;
  ChatViewModel? _chatViewModel;
  LoginViewModel? _loginViewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatViewModel = context.read<ChatViewModel>();
    _loginViewModel = context.read<LoginViewModel>();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMessages();
    });

    _messageController.addListener(_onTyping);
    _startRealtimeSync();
  }

  void _startRealtimeSync() {
    _realtimeSyncTimer?.cancel();
    _realtimeSyncTimer =
        Timer.periodic(const Duration(milliseconds: 1000), (_) async {
      if (!mounted) return;
      final userId = context.read<LoginViewModel>().user?.intId;
      if (userId == null || userId == 0) return;

      final hasNew = await context
          .read<ChatViewModel>()
          .syncMessages(widget.conversationId, userId);

      if (hasNew && mounted) {
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _realtimeSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _messageController.removeListener(_onTyping);
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();

    // Leave chat dan kirim stop typing secara aman tanpa context.read
    final userId = _loginViewModel?.user?.intId;
    if (userId != null && userId > 0) {
      _chatViewModel?.sendTypingIndicator(
            widget.conversationId, userId, false);
    }
    _chatViewModel?.leaveChat();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    if (state == AppLifecycleState.resumed) {
      // Sinkronisasi pesan yang terlewat
      context.read<ChatViewModel>().syncMessages(widget.conversationId, userId);
      context.read<ChatViewModel>().markAsRead(widget.conversationId, userId);
    }
  }

  void _loadMessages() {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId != null && userId > 0) {
      context.read<ChatViewModel>().fetchMessages(widget.conversationId, userId);
    }
  }

  Timer? _typingDebounce;

  void _onTyping() {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    final chatVM = context.read<ChatViewModel>();

    if (_messageController.text.isNotEmpty) {
      chatVM.sendTypingIndicator(widget.conversationId, userId, true);

      // Stop typing setelah 3 detik idle
      _typingDebounce?.cancel();
      _typingDebounce = Timer(const Duration(seconds: 3), () {
        chatVM.sendTypingIndicator(widget.conversationId, userId, false);
      });
    } else {
      chatVM.sendTypingIndicator(widget.conversationId, userId, false);
    }
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    context.read<ChatViewModel>().sendMessage(
          conversationId: widget.conversationId,
          senderId: userId,
          message: message,
        );

    _messageController.clear();

    // Scroll ke bawah
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.read<LoginViewModel>().user?.intId ?? 0;
    final avatarUrl = widget.otherAvatar != null && widget.otherAvatar!.isNotEmpty
        ? ApiConstants.getImageUrl(widget.otherAvatar!)
        : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundImage:
                      avatarUrl != null
                          ? NetworkImage(
                              avatarUrl,
                              headers: const {
                                'ngrok-skip-browser-warning': 'true',
                              },
                            )
                          : null,
                  child: avatarUrl == null
                      ? Text(widget.otherName.isNotEmpty
                          ? widget.otherName[0].toUpperCase()
                          : '?')
                      : null,
                ),
                if (widget.isOnline)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const Gap(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Consumer<ChatViewModel>(
                    builder: (context, chatVM, _) {
                      if (chatVM.isOtherUserTyping) {
                        return const Text(
                          'sedang mengetik...',
                          style: TextStyle(fontSize: 12, color: Colors.green),
                        );
                      }
                      return Text(
                        widget.isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: 12,
                          color: widget.isOnline
                              ? Colors.green
                              : Colors.grey.shade500,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: Consumer<ChatViewModel>(
              builder: (context, chatVM, _) {
                if (chatVM.isLoadingMessages) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (chatVM.messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 48, color: Colors.grey.shade400),
                        const Gap(12),
                        Text(
                          'Belum ada pesan',
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const Gap(4),
                        Text(
                          'Kirim pesan pertama!',
                          style: TextStyle(
                              color: Colors.grey.shade500, fontSize: 13),
                        ),
                      ],
                    ),
                  );
                }

                // Auto-scroll ke bawah saat ada pesan baru
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  itemCount: chatVM.messages.length,
                  itemBuilder: (context, index) {
                    final msg = chatVM.messages[index];
                    final isMe = msg.senderId == currentUserId;
                    final showDate = index == 0 ||
                        _shouldShowDate(chatVM.messages[index - 1], msg);

                    return Column(
                      children: [
                        if (showDate) _buildDateDivider(msg.createdAt),
                        _buildMessageBubble(msg, isMe),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // Typing indicator
          Consumer<ChatViewModel>(
            builder: (context, chatVM, _) {
              if (!chatVM.isOtherUserTyping) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.carbonSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderDark),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 10,
                            child: _TypingDots(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Message input
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildDateDivider(String? dateStr) {
    final label = _formatDateLabel(dateStr);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.carbonSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.borderDark),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }

  bool _shouldShowDate(ChatMessageModel prev, ChatMessageModel current) {
    if (prev.createdAt == null || current.createdAt == null) return false;
    try {
      final prevDate = DateTime.parse(prev.createdAt!);
      final currDate = DateTime.parse(current.createdAt!);
      return prevDate.day != currDate.day ||
          prevDate.month != currDate.month ||
          prevDate.year != currDate.year;
    } catch (_) {
      return false;
    }
  }

  Widget _buildMessageBubble(ChatMessageModel msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF8B5CF6) : const Color(0xFF1F1E28),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
            const Gap(4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatMessageTime(msg.createdAt),
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe
                        ? Colors.white.withValues(alpha: 0.78)
                        : const Color(0xFF8A8999),
                  ),
                ),
                if (isMe) ...[
                  const Gap(4),
                  _buildStatusIcon(msg.status, isMe),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIcon(String status, bool isMe) {
    IconData icon;
    Color color;

    switch (status) {
      case 'read':
        icon = Icons.done_all;
        color = Colors.lightBlueAccent;
        break;
      case 'delivered':
        icon = Icons.done_all;
        color = Colors.white70;
        break;
      case 'failed':
        icon = Icons.error_outline;
        color = Colors.redAccent;
        break;
      default: // 'sent'
        icon = Icons.done;
        color = Colors.white70;
    }

    return Icon(icon, size: 14, color: color);
  }

  Widget _buildMessageInput() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: const BoxDecoration(
          color: AppColors.obsidianBg,
          border: Border(
            top: BorderSide(color: AppColors.borderDark),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                focusNode: _focusNode,
                maxLines: 4,
                minLines: 1,
                style: const TextStyle(color: AppColors.deepSlate),
                cursorColor: AppColors.sereneBlue,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  hintStyle: const TextStyle(color: AppColors.textLight),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.mistBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(color: AppColors.sereneBlue),
                  ),
                  filled: true,
                  fillColor: AppColors.carbonSurface,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
              ),
            ),
            const Gap(8),
            Consumer<ChatViewModel>(
              builder: (context, chatVM, _) {
                return ElevatedButton(
                  onPressed: chatVM.isSending ? null : _sendMessage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Kirim',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatMessageTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  String _formatDateLabel(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final messageDate = DateTime(date.year, date.month, date.day);

      if (messageDate == today) return 'Hari ini';
      if (messageDate == today.subtract(const Duration(days: 1))) {
        return 'Kemarin';
      }

      const months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
      ];
      return '${date.day} ${months[date.month]} ${date.year}';
    } catch (_) {
      return '';
    }
  }
}

/// Widget animasi titik-titik typing
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(3, (i) {
            final delay = i * 0.2;
            final value = (_controller.value - delay).clamp(0.0, 1.0);
            final opacity = (value < 0.5 ? value * 2 : 2 - value * 2).clamp(0.3, 1.0);
            return Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade600.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
