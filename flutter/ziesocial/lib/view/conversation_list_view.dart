import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/chat_message_model.dart';
import 'package:ziesocial/model/conversation_model.dart';
import 'package:ziesocial/view/chat_room_view.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/chat_viewmodel.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class ConversationListView extends StatefulWidget {
  final bool isVisible;
  const ConversationListView({super.key, this.isVisible = true});

  @override
  State<ConversationListView> createState() => _ConversationListViewState();
}

class _ConversationListViewState extends State<ConversationListView> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  ConversationModel? _selectedConversation;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadConversations();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadConversations() async {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    final chatVM = context.read<ChatViewModel>();
    await chatVM.fetchConversations(userId);
    if (!mounted) return;

    if (MediaQuery.of(context).size.width >= 760 &&
        _selectedConversation == null &&
        chatVM.conversations.isNotEmpty) {
      _selectConversation(chatVM.conversations.first);
    }
  }

  void _selectConversation(ConversationModel conv) {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    setState(() => _selectedConversation = conv);
    final chatVM = context.read<ChatViewModel>();
    chatVM.fetchMessages(conv.id, userId).then((_) => _scrollToBottom());

    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!mounted || !widget.isVisible || _selectedConversation == null) return;
      final uid = context.read<LoginViewModel>().user?.intId;
      if (uid == null || uid == 0) return;
      final hasNew =
          await chatVM.syncMessages(_selectedConversation!.id, uid);
      if (hasNew && mounted) _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final conv = _selectedConversation;
    final text = _messageController.text.trim();
    final userId = context.read<LoginViewModel>().user?.intId;
    if (conv == null || text.isEmpty || userId == null || userId == 0) return;

    _messageController.clear();
    await context.read<ChatViewModel>().sendMessage(
          conversationId: conv.id,
          senderId: userId,
          message: text,
        );
    _scrollToBottom();
  }

  Future<void> _pickImageForMessage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Gambar "${picked.name}" siap dikirim.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openNewChatDialog() async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.intId;
    if (userId == null || userId == 0) return;

    final searchCtrl = TextEditingController();
    List<dynamic> results = [];
    bool loading = true;

    Future<void> doSearch(
      String query,
      void Function(void Function()) setModalState,
    ) async {
      setModalState(() => loading = true);
      try {
        final url = query.trim().isEmpty
            ? '${ApiConstants.searchUsers}?user_id=$userId'
            : '${ApiConstants.searchUsers}?user_id=$userId&query=${Uri.encodeComponent(query.trim())}';
        final res = await loginVM.apiClient.get(url);
        setModalState(() {
          results = (res['data'] as List?) ?? [];
          loading = false;
        });
      } catch (_) {
        setModalState(() => loading = false);
      }
    }

    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (dialogCtx) {
        bool initialized = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            if (!initialized) {
              initialized = true;
              doSearch('', setModalState);
            }
            return Dialog(
              backgroundColor: const Color(0xFF14131A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: AppColors.borderSubtle),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 420, maxHeight: 500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                      child: Row(
                        children: [
                          const Text(
                            'Pesan Baru',
                            style: TextStyle(
                              color: AppColors.offWhite,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.mutedText, size: 20),
                            onPressed: () => Navigator.pop(dialogCtx),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: searchCtrl,
                        style: const TextStyle(
                            color: AppColors.offWhite, fontSize: 13.5),
                        onChanged: (v) => doSearch(v, setModalState),
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau username...',
                          hintStyle:
                              const TextStyle(color: AppColors.subtleText),
                          prefixIcon: const Icon(Icons.search_rounded,
                              color: AppColors.mutedText, size: 19),
                          filled: true,
                          fillColor: const Color(0xFF1C1B24),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide:
                                const BorderSide(color: AppColors.borderSubtle),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide:
                                const BorderSide(color: AppColors.borderPurple),
                          ),
                        ),
                      ),
                    ),
                    const Gap(10),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    Flexible(
                      child: loading
                          ? const Padding(
                              padding: EdgeInsets.all(28),
                              child: Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.purple),
                              ),
                            )
                          : results.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.all(28),
                                  child: Center(
                                    child: Text(
                                      'Pengguna tidak ditemukan',
                                      style: TextStyle(
                                          color: AppColors.mutedText,
                                          fontSize: 13),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: results.length,
                                  itemBuilder: (_, idx) {
                                    final u = results[idx];
                                    final otherId = u['id'] is int
                                        ? u['id'] as int
                                        : int.parse(u['id'].toString());
                                    final name =
                                        u['name']?.toString() ?? 'Pengguna';
                                    final username =
                                        u['username']?.toString() ?? '';
                                    final avatar = u['avatar']?.toString();

                                    return ListTile(
                                      leading: ZiesocialAvatar(
                                        name: name,
                                        avatar: avatar,
                                        radius: 19,
                                      ),
                                      title: Text(
                                        name,
                                        style: const TextStyle(
                                          color: AppColors.offWhite,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '@$username',
                                        style: const TextStyle(
                                          color: AppColors.mutedText,
                                          fontSize: 12,
                                        ),
                                      ),
                                      onTap: () async {
                                        Navigator.pop(dialogCtx);
                                        await _startChat(
                                            otherId, name, avatar, username);
                                      },
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _startChat(
    int otherUserId,
    String otherName,
    String? otherAvatar,
    String username,
  ) async {
    final userId = context.read<LoginViewModel>().user?.intId;
    if (userId == null || userId == 0) return;

    final chatVM = context.read<ChatViewModel>();
    final conversationId =
        await chatVM.getOrCreateConversation(userId, otherUserId);

    if (conversationId == null || !mounted) {
      if (mounted && chatVM.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(chatVM.error!)),
        );
      }
      return;
    }

    await chatVM.fetchConversations(userId);
    if (!mounted) return;

    final conv = chatVM.conversations.firstWhere(
      (c) => c.id == conversationId,
      orElse: () => ConversationModel(
        id: conversationId,
        otherUserId: otherUserId,
        otherUsername: username,
        otherName: otherName,
        otherAvatar: otherAvatar,
      ),
    );

    if (MediaQuery.of(context).size.width >= 760) {
      _selectConversation(conv);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomView(
            conversationId: conv.id,
            otherUserId: conv.otherUserId,
            otherName: conv.otherName,
            otherAvatar: conv.otherAvatar,
          ),
        ),
      );
    }
  }

  String _formatClock(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<LoginViewModel>().user;
    final myUsername = (user?.username.isNotEmpty == true)
        ? user!.username
        : (user?.name ?? 'Pesan');

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 760;

          if (!isDesktop) {
            return _buildMobileLayout(myUsername);
          }

          // Split 2-pane card persis seperti PDF halaman 1
          return Padding(
            padding: const EdgeInsets.all(18),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0E0D13),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF22202E), width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  SizedBox(
                    width: 288,
                    child: _buildConversationPane(myUsername, isDesktop: true),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Color(0xFF22202E),
                  ),
                  Expanded(
                    child: _buildChatPane(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMobileLayout(String myUsername) {
    final canPop = Navigator.canPop(context);
    return SafeArea(
      child: Column(
        children: [
          Container(
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(
              color: AppColors.sidebarBg,
              border: Border(
                bottom: BorderSide(color: AppColors.borderSubtle),
              ),
            ),
            child: Row(
              children: [
                if (canPop)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: AppColors.offWhite),
                    onPressed: () => Navigator.pop(context),
                  )
                else
                  const Gap(10),
                Text(
                  myUsername,
                  style: const TextStyle(
                    color: AppColors.offWhite,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                _buildComposeSquareButton(),
                const Gap(8),
              ],
            ),
          ),
          Expanded(
            child: _buildConversationListOnly(isDesktop: false),
          ),
        ],
      ),
    );
  }

  Widget _buildComposeSquareButton() {
    return Material(
      color: const Color(0xFF8B5CF6),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: _openNewChatDialog,
        child: const SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            Icons.edit_note_rounded,
            color: Colors.white,
            size: 19,
          ),
        ),
      ),
    );
  }

  Widget _buildConversationPane(String myUsername, {required bool isDesktop}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Left header: username + purple compose square (PDF hal 1)
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF22202E), width: 1),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  myUsername,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.offWhite,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _buildComposeSquareButton(),
            ],
          ),
        ),
        Expanded(
          child: _buildConversationListOnly(isDesktop: isDesktop),
        ),
      ],
    );
  }

  Widget _buildConversationListOnly({required bool isDesktop}) {
    return Consumer<ChatViewModel>(
      builder: (context, chatVM, _) {
        if (chatVM.isLoadingConversations && chatVM.conversations.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.purple),
          );
        }

        if (chatVM.conversations.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada percakapan.\nKlik tombol ungu di atas untuk mulai chat.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText, fontSize: 12.5),
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: chatVM.conversations.length,
          itemBuilder: (context, index) {
            final conv = chatVM.conversations[index];
            final isSelected =
                isDesktop && _selectedConversation?.id == conv.id;
            final timeStr = _formatClock(conv.lastMessageTime);

            return InkWell(
              onTap: () {
                if (isDesktop) {
                  _selectConversation(conv);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatRoomView(
                        conversationId: conv.id,
                        otherUserId: conv.otherUserId,
                        otherName: conv.otherName,
                        otherAvatar: conv.otherAvatar,
                      ),
                    ),
                  );
                }
              },
              child: Container(
                color: isSelected
                    ? const Color(0xFF1A1527)
                    : Colors.transparent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    ZiesocialAvatar(
                      name: conv.otherName.isNotEmpty
                          ? conv.otherName
                          : conv.otherUsername,
                      avatar: conv.otherAvatar,
                      radius: 21,
                      fontSize: 15,
                    ),
                    const Gap(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  conv.otherName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.offWhite,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (timeStr.isNotEmpty)
                                Text(
                                  timeStr,
                                  style: const TextStyle(
                                    color: AppColors.subtleText,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                          const Gap(3),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  conv.lastMessage ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.mutedText,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              if (conv.unreadCount > 0) ...[
                                const Gap(6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: const BoxDecoration(
                                    color: AppColors.purple,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${conv.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChatPane() {
    final conv = _selectedConversation;
    final myUserId = context.watch<LoginViewModel>().user?.intId ?? 0;

    if (conv == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline_rounded,
                size: 46, color: AppColors.subtleText),
            Gap(10),
            Text(
              'Pilih percakapan untuk mulai mengobrol',
              style: TextStyle(color: AppColors.mutedText, fontSize: 13.5),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Right chat header: Avatar + name + @username (PDF hal 1)
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Color(0xFF22202E), width: 1),
            ),
          ),
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ProfileView(userId: conv.otherUserId.toString()),
                ),
              );
            },
            child: Row(
              children: [
                ZiesocialAvatar(
                  name: conv.otherName.isNotEmpty
                      ? conv.otherName
                      : conv.otherUsername,
                  avatar: conv.otherAvatar,
                  radius: 17,
                  fontSize: 13,
                ),
                const Gap(12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conv.otherName,
                      style: const TextStyle(
                        color: AppColors.offWhite,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '@${conv.otherUsername}',
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Messages area
        Expanded(
          child: Consumer<ChatViewModel>(
            builder: (context, chatVM, _) {
              final msgs = chatVM.messages
                  .where((m) => m.conversationId == conv.id)
                  .toList();

              if (chatVM.isLoadingMessages && msgs.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.purple),
                );
              }

              return ListView.builder(
                controller: _scrollController,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                itemCount: msgs.length,
                itemBuilder: (_, idx) {
                  final msg = msgs[idx];
                  final isMine = msg.senderId == myUserId;
                  return _buildBubble(msg, isMine);
                },
              );
            },
          ),
        ),

        // Composer bar persis PDF hal 1: Image icon + "Tulis pesan..." + "Kirim"
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Color(0xFF22202E), width: 1),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _pickImageForMessage,
                tooltip: 'Kirim gambar',
                icon: const Icon(
                  Icons.image_outlined,
                  color: Color(0xFF9B7BFF),
                  size: 21,
                ),
              ),
              const Gap(4),
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1922),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFF262432)),
                  ),
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _sendMessage(),
                    style: const TextStyle(
                      color: AppColors.offWhite,
                      fontSize: 13.5,
                    ),
                    cursorColor: AppColors.purpleLight,
                    decoration: const InputDecoration(
                      hintText: 'Tulis pesan...',
                      hintStyle: TextStyle(
                        color: Color(0xFF8A8999),
                        fontSize: 13.5,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ),
              const Gap(10),
              ElevatedButton(
                onPressed: _sendMessage,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5CF6),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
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
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(ChatMessageModel msg, bool isMine) {
    final timeStr = _formatClock(msg.createdAt);
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: isMine
              ? const Color(0xFF8B5CF6)
              : const Color(0xFF1F1E28),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment:
              isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                height: 1.35,
              ),
            ),
            if (timeStr.isNotEmpty) ...[
              const Gap(4),
              Text(
                timeStr,
                style: TextStyle(
                  color: isMine
                      ? Colors.white.withValues(alpha: 0.78)
                      : const Color(0xFF8A8999),
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
