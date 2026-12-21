import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';
import 'package:ziesocial/core/app_colors.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/view/profile_view.dart';
import 'package:ziesocial/viewmodel/login_viewmodel.dart';
import 'package:ziesocial/viewmodel/post_viewmodel.dart';
import 'package:ziesocial/viewmodel/profile_viewmodel.dart';
import 'package:ziesocial/widget/ziesocial_avatar.dart';

class AllAccountsView extends StatefulWidget {
  const AllAccountsView({super.key});

  @override
  State<AllAccountsView> createState() => _AllAccountsViewState();
}

class _AllAccountsViewState extends State<AllAccountsView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _accounts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAccounts());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts({String query = ''}) async {
    final loginVM = context.read<LoginViewModel>();
    final userId = loginVM.user?.id;
    if (userId == null || userId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final url = query.trim().isEmpty
          ? '${ApiConstants.searchUsers}?user_id=$userId'
          : '${ApiConstants.searchUsers}?user_id=$userId&query=${Uri.encodeQueryComponent(query.trim())}';
      final res = await loginVM.apiClient.get(url);
      final raw = (res['data'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _accounts =
            raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFollow(Map<String, dynamic> user) async {
    final currentUserId = context.read<LoginViewModel>().user?.id;
    if (currentUserId == null || currentUserId.isEmpty) return;

    final targetId = user['id'].toString();
    final result = await context.read<ProfileViewModel>().toggleFollow(
          targetUserId: targetId,
          currentUserId: currentUserId,
        );
    if (!mounted || result == null) return;

    setState(() => user['is_following'] = result);
    context.read<PostViewModel>().fetchPosts(userId: currentUserId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Semua Akun',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.offWhite,
              ),
            ),
            const Gap(14),
            TextField(
              controller: _searchController,
              style: const TextStyle(color: AppColors.offWhite, fontSize: 14),
              onChanged: (val) => _loadAccounts(query: val),
              decoration: InputDecoration(
                hintText: 'Cari nama atau username...',
                hintStyle: const TextStyle(color: AppColors.subtleText),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.mutedText,
                  size: 20,
                ),
                filled: true,
                fillColor: AppColors.cardDark,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.borderPurple),
                ),
              ),
            ),
            const Gap(16),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.purple),
                    )
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!,
                                  style: const TextStyle(
                                      color: AppColors.mutedText)),
                              const Gap(10),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.purple,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => _loadAccounts(
                                    query: _searchController.text),
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        )
                      : _accounts.isEmpty
                          ? const Center(
                              child: Text(
                                'Belum ada akun ditemukan.',
                                style: TextStyle(color: AppColors.mutedText),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _accounts.length,
                              separatorBuilder: (_, _) => const Gap(10),
                              itemBuilder: (context, index) {
                                final u = _accounts[index];
                                final isFollowing = u['is_following'] == true;
                                final name = u['name']?.toString() ?? 'Pengguna';
                                final username = u['username']?.toString() ?? '';
                                final avatar = u['avatar']?.toString();

                                return Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.cardDark,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: AppColors.borderSubtle),
                                  ),
                                  child: ListTile(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ProfileView(
                                              userId: u['id'].toString()),
                                        ),
                                      );
                                    },
                                    leading: ZiesocialAvatar(
                                      name: name,
                                      avatar: avatar,
                                      radius: 21,
                                    ),
                                    title: Text(
                                      name,
                                      style: const TextStyle(
                                        color: AppColors.offWhite,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    subtitle: Text(
                                      username,
                                      style: const TextStyle(
                                        color: AppColors.mutedText,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    trailing: GestureDetector(
                                      onTap: () => _toggleFollow(u),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isFollowing
                                              ? const Color(0xFF22212B)
                                              : AppColors.purple,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          isFollowing ? 'Mengikuti' : 'Ikuti',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
