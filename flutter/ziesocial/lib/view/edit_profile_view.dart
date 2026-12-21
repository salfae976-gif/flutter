import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/model/user_profile_model.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/viewmodel/story_viewmodel.dart';
import 'package:ziesocial/widget/app_button.dart';
import 'package:ziesocial/widget/app_text_field.dart';

class EditProfileView extends StatefulWidget {
  final UserProfileModel profile;

  const EditProfileView({super.key, required this.profile});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  final ImagePicker _picker = ImagePicker();
  File? _newAvatarFile;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _usernameController = TextEditingController(text: widget.profile.username);
    _bioController = TextEditingController(text: widget.profile.bio);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 800,
    );

    if (picked == null) return;

    setState(() {
      _newAvatarFile = File(picked.path);
    });
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAvatar(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Ambil Foto Kamera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickAvatar(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final bio = _bioController.text.trim();

    if (name.isEmpty || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan username tidak boleh kosong.')),
      );
      return;
    }

    final userId = context.read<LoginViewModel>().user?.id;
    if (userId == null || userId.isEmpty) return;

    final updatedData = await context.read<ProfileViewModel>().updateProfile(
          userId: userId,
          name: name,
          username: username,
          bio: bio,
          newAvatarPath: _newAvatarFile?.path,
        );

    if (!mounted) return;

    if (updatedData != null) {
      // Perbarui user di LoginViewModel, StoryViewModel dan refresh feed
      context.read<LoginViewModel>().updateUser(
            name: name,
            username: username,
            bio: bio,
            avatar: updatedData['avatar'],
          );

      final parsedId = int.tryParse(userId);
      if (parsedId != null) {
        context.read<StoryViewModel>().syncUserProfile(
              userId: parsedId,
              name: name,
              username: username,
              avatar: updatedData['avatar']?.toString(),
            );
      }

      context.read<PostViewModel>().fetchPosts(userId: userId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.pop(context, true);
    } else {
      final errorMsg = context.read<ProfileViewModel>().errorMessage ??
          'Gagal memperbarui profil.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUpdating = context.watch<ProfileViewModel>().isUpdating;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profil'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
              // Foto Profil dengan Badge Kamera
              Center(
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.storyGradient,
                      ),
                      child: CircleAvatar(
                        radius: 54,
                        backgroundColor: AppColors.carbonSurface,
                        backgroundImage: _newAvatarFile != null
                            ? FileImage(_newAvatarFile!)
                            : (widget.profile.avatar != null &&
                                    widget.profile.avatar!.isNotEmpty
                                ? NetworkImage(
                                    widget.profile.avatarUrl,
                                    headers: const {
                                      'ngrok-skip-browser-warning': 'true',
                                    },
                                  )
                                : null) as ImageProvider?,
                        child: _newAvatarFile == null &&
                                (widget.profile.avatar == null ||
                                    widget.profile.avatar!.isEmpty)
                            ? Text(
                                widget.profile.name.isNotEmpty
                                    ? widget.profile.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.noirGoldSoft,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Material(
                        color: AppColors.sereneBlue,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _showImagePickerSheet,
                          child: const Padding(
                            padding: EdgeInsets.all(9.0),
                            child: Icon(
                              Icons.camera_alt_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(10),
              TextButton(
                onPressed: _showImagePickerSheet,
                child: const Text('Ganti Foto Profil'),
              ),
              const Gap(24),

              // Form Edit Nama
              AppTextField(
                controller: _nameController,
                labelText: 'Nama Lengkap',
                prefixIcon: const Icon(Icons.person_outline),
              ),
              const Gap(16),

              // Form Edit Username
              AppTextField(
                controller: _usernameController,
                labelText: 'Username',
                prefixIcon: const Icon(Icons.alternate_email),
              ),
              const Gap(16),

              // Form Edit Bio
              AppTextField(
                controller: _bioController,
                labelText: 'Bio',
                prefixIcon: const Icon(Icons.info_outline),
                maxLines: 3,
              ),
              const Gap(32),

              // Tombol Simpan
              AppButton(
                text: 'Simpan Perubahan',
                isLoading: isUpdating,
                onPressed: _saveProfile,
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

