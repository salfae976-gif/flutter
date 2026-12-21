import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/story_model.dart';
import 'package:ziesocial/view/story_viewer_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class StoriesTray extends StatelessWidget {
  const StoriesTray({super.key});

  Future<void> _openCreateStorySheet(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.borderSubtle),
      ),
      builder: (_) => const _CreateStoryBottomSheet(),
    );
  }

  Future<void> _openNoteDialog(BuildContext context) async {
    final storyVM = context.read<StoryViewModel>();
    final controller = TextEditingController(text: storyVM.myNote);

    final result = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.68),
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF18171F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        title: const Text(
          'Catatan Baru',
          style: TextStyle(
            color: AppColors.offWhite,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          style: const TextStyle(color: AppColors.offWhite, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Bagikan catatan singkat...',
            hintStyle: const TextStyle(color: AppColors.subtleText),
            filled: true,
            fillColor: AppColors.cardDark,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borderPurple),
            ),
          ),
        ),
        actions: [
          if (storyVM.myNote.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, ''),
              child: const Text(
                'Hapus',
                style: TextStyle(color: AppColors.heartRed),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, controller.text.trim()),
            child: const Text(
              'Simpan',
              style: TextStyle(
                color: AppColors.purpleLight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (result != null && context.mounted) {
      storyVM.setMyNote(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<LoginViewModel>().user;
    final profile = context.watch<ProfileViewModel>().profile;
    final storyVM = context.watch<StoryViewModel>();

    final myAvatar = (user != null && user.avatar.isNotEmpty)
        ? user.avatar
        : (profile != null &&
                user != null &&
                profile.id == user.id &&
                profile.avatar != null &&
                profile.avatar!.isNotEmpty
            ? profile.avatar
            : null);

    return Container(
      height: 132,
      color: Colors.transparent,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        scrollDirection: Axis.horizontal,
        itemCount: storyVM.userStories.length + 1,
        separatorBuilder: (_, _) => const Gap(18),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _buildMyStoryItem(
              context,
              name: user?.name ?? user?.username ?? 'Anda',
              avatar: myAvatar,
              note: storyVM.myNote,
            );
          }
          final story = storyVM.userStories[index - 1];
          final note = storyVM.noteForUser(story.userId);
          return _buildUserStoryItem(context, story, note: note);
        },
      ),
    );
  }

  Widget _buildMyStoryItem(
    BuildContext context, {
    required String name,
    String? avatar,
    required String note,
  }) {
    final hasNote = note.isNotEmpty;
    return SizedBox(
      width: 78,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Bubble Catatan (sesuai halaman 7 PDF)
          GestureDetector(
            onTap: () => _openNoteDialog(context),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 78),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
              decoration: BoxDecoration(
                color: hasNote
                    ? const Color(0xFF1F1536)
                    : const Color(0xFF24232B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: hasNote
                      ? const Color(0xFF6D4AFF)
                      : const Color(0xFF31303C),
                  width: hasNote ? 1.2 : 1,
                ),
              ),
              child: Text(
                hasNote ? note : 'Catatan...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: hasNote ? FontWeight.w700 : FontWeight.w500,
                  color: hasNote ? Colors.white : const Color(0xFF908F9C),
                ),
              ),
            ),
          ),
          const Gap(6),
          // Avatar dengan Ring Ungu + Tombol + (sesuai halaman 1 & 7 PDF)
          GestureDetector(
            onTap: () => _openCreateStorySheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ZiesocialAvatar(
                  name: name,
                  avatar: avatar,
                  radius: 26,
                  showRing: true,
                  ringColor: const Color(0xFF6D4AFF),
                  ringWidth: 1.4,
                  fontSize: 19,
                ),
                Positioned(
                  right: -1,
                  bottom: 0,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF09090C),
                        width: 1.6,
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Gap(6),
          const Text(
            'Catatanmu',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF9A99A6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserStoryItem(
    BuildContext context,
    UserStory story, {
    String? note,
  }) {
    final hasNote = note != null && note.isNotEmpty;
    return GestureDetector(
      onTap: () {
        context.read<StoryViewModel>().markStoryAsViewed(story.userId);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StoryViewerView(userStory: story),
          ),
        );
      },
      child: SizedBox(
        width: 78,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (hasNote) ...[
              Container(
                constraints: const BoxConstraints(maxWidth: 78),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1536),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF6D4AFF), width: 1.2),
                ),
                child: Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const Gap(6),
            ] else
              const SizedBox(height: 30),
            ZiesocialAvatar(
              name: story.name,
              avatar: story.avatar,
              radius: 26,
              showRing: true,
              ringColor: story.hasUnviewed
                  ? AppColors.purple
                  : const Color(0xFF343146),
              ringWidth: story.hasUnviewed ? 1.8 : 1.2,
              fontSize: 19,
            ),
            const Gap(6),
            Text(
              story.name.split(' ').first.toLowerCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    story.hasUnviewed ? FontWeight.w600 : FontWeight.w400,
                color: story.hasUnviewed
                    ? AppColors.offWhite
                    : AppColors.mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateStoryBottomSheet extends StatefulWidget {
  const _CreateStoryBottomSheet();

  @override
  State<_CreateStoryBottomSheet> createState() =>
      _CreateStoryBottomSheetState();
}

class _CreateStoryBottomSheetState extends State<_CreateStoryBottomSheet> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  bool _isLoadingUsers = true;
  List<Map<String, dynamic>> _availableUsers = [];
  final List<TaggedUser> _taggedUsers = [];

  @override
  void initState() {
    super.initState();
    _loadUsersForTag();
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _loadUsersForTag() async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) {
      setState(() => _isLoadingUsers = false);
      return;
    }

    try {
      final res = await loginVM.apiClient
          .get('${ApiConstants.searchUsers}?user_id=$userId');
      final List raw = res['data'] ?? [];
      if (!mounted) return;
      setState(() {
        _availableUsers =
            raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoadingUsers = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingUsers = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() {
      _selectedImage = File(picked.path);
    });
  }

  void _toggleTagUser(Map<String, dynamic> user) {
    final id = user['id'].toString();
    final idx = _taggedUsers.indexWhere((t) => t.id == id);
    setState(() {
      if (idx != -1) {
        _taggedUsers.removeAt(idx);
      } else {
        _taggedUsers.add(
          TaggedUser(
            id: id,
            username: user['username']?.toString() ?? '',
            name: user['name']?.toString() ?? '',
          ),
        );
      }
    });
  }

  void _publishStory() {
    if (_selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.elevatedDark,
          content: Text('Pilih foto cerita terlebih dahulu.'),
        ),
      );
      return;
    }

    final user = context.read<LoginViewModel>().user;
    final captionText = _captionController.text.trim();
    final newItem = StoryItem(
      id: 'story_${DateTime.now().millisecondsSinceEpoch}',
      mediaUrl: _selectedImage!.path,
      caption: captionText.isNotEmpty ? captionText : 'Cerita hari ini',
      timestamp: DateTime.now(),
      taggedUsers: List<TaggedUser>.from(_taggedUsers),
    );

    context.read<StoryViewModel>().addUserStory(
          newItem,
          user?.intId ?? 1,
          user?.username ?? 'saya',
          user?.name ?? 'Cerita Saya',
          avatar: user?.avatar,
        );

    Navigator.pop(context);

    final tagInfo = _taggedUsers.isNotEmpty
        ? ' (menandai ${_taggedUsers.map((t) => '@${t.username}').join(', ')})'
        : '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1B1A23),
        content: Text(
          'Cerita berhasil dibagikan!$tagInfo',
          style: const TextStyle(color: AppColors.offWhite),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Gap(12),
            Row(
              children: [
                const Text(
                  'Buat Cerita Baru',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.offWhite,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: AppColors.mutedText),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Gap(8),
            GestureDetector(
              onTap: () => _pickImage(ImageSource.gallery),
              child: Container(
                height: 185,
                decoration: BoxDecoration(
                  color: AppColors.bgDark,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                clipBehavior: Clip.antiAlias,
                child: _selectedImage == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_photo_alternate_outlined,
                              size: 40, color: AppColors.purpleLight),
                          const Gap(8),
                          const Text(
                            'Pilih foto cerita',
                            style: TextStyle(
                              color: AppColors.offWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Gap(10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _pickImage(ImageSource.gallery),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.purpleLight,
                                  side: const BorderSide(
                                      color: AppColors.borderSubtle),
                                ),
                                icon: const Icon(Icons.photo_library_outlined,
                                    size: 16),
                                label: const Text('Galeri'),
                              ),
                              const Gap(10),
                              OutlinedButton.icon(
                                onPressed: () => _pickImage(ImageSource.camera),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.purpleLight,
                                  side: const BorderSide(
                                      color: AppColors.borderSubtle),
                                ),
                                icon: const Icon(Icons.camera_alt_outlined,
                                    size: 16),
                                label: const Text('Kamera'),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_selectedImage!, fit: BoxFit.cover),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedImage = null),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const Gap(14),
            TextField(
              controller: _captionController,
              style: const TextStyle(color: AppColors.offWhite),
              decoration: InputDecoration(
                hintText: 'Tulis caption cerita...',
                hintStyle: const TextStyle(color: AppColors.subtleText),
                prefixIcon: const Icon(Icons.edit_outlined,
                    color: AppColors.purpleLight),
                filled: true,
                fillColor: AppColors.bgDark,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: AppColors.borderPurple, width: 1.4),
                ),
              ),
            ),
            const Gap(14),
            Text(
              'Tag Teman (${_taggedUsers.length})',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                color: AppColors.offWhite,
              ),
            ),
            const Gap(8),
            if (_isLoadingUsers)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.purple,
                    ),
                  ),
                ),
              )
            else if (_availableUsers.isEmpty)
              const Text(
                'Belum ada akun lain untuk ditandai.',
                style: TextStyle(fontSize: 12.5, color: AppColors.mutedText),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableUsers.map((u) {
                  final id = u['id'].toString();
                  final isTagged = _taggedUsers.any((t) => t.id == id);
                  final username = u['username']?.toString() ?? '';
                  return FilterChip(
                    selected: isTagged,
                    onSelected: (_) => _toggleTagUser(u),
                    selectedColor: AppColors.purple,
                    backgroundColor: AppColors.elevatedDark,
                    side: BorderSide(
                      color: isTagged
                          ? AppColors.purple
                          : AppColors.borderSubtle,
                    ),
                    checkmarkColor: Colors.white,
                    label: Text(
                      '@$username',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isTagged ? Colors.white : AppColors.offWhite,
                      ),
                    ),
                  );
                }).toList(),
              ),
            const Gap(18),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _publishStory,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.purple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  'Bagikan Cerita',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
