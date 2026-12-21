import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/user_profile_model.dart';

class ProfileViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  ProfileViewModel(this._apiClient);

  UserProfileModel? _profile;
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;

  UserProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;

  Future<void> fetchProfile(String userId, {String? currentUserId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final current = currentUserId ?? userId;
      final response = await _apiClient.get(
        '${ApiConstants.getUserProfile}?user_id=$userId&current_user_id=$current',
      );

      _profile = UserProfileModel.fromJson(response);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> updateProfile({
    required String userId,
    required String name,
    required String username,
    String bio = '',
    String? newAvatarPath,
  }) async {
    _isUpdating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      Map<String, dynamic> response;

      if (newAvatarPath != null && newAvatarPath.isNotEmpty) {
        response = await _apiClient.upload(
          ApiConstants.updateProfile,
          filePath: newAvatarPath,
          fieldName: 'avatar',
          fields: {
            'user_id': userId,
            'name': name.trim(),
            'username': username.trim(),
            'bio': bio.trim(),
          },
        );
      } else {
        response = await _apiClient.post(
          ApiConstants.updateProfile,
          body: {
            'user_id': userId,
            'name': name.trim(),
            'username': username.trim(),
            'bio': bio.trim(),
          },
        );
      }

      final updatedUser = response['user'];
      if (_profile != null && updatedUser != null) {
        _profile = _profile!.copyWith(
          name: updatedUser['name'] ?? name,
          username: updatedUser['username'] ?? username,
          bio: updatedUser['bio'] ?? bio,
          avatar: updatedUser['avatar'] ?? _profile!.avatar,
        );
      }

      return updatedUser != null ? Map<String, dynamic>.from(updatedUser) : null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  void removeDeletedPost(String postId) {
    if (_profile != null) {
      final updatedPosts =
          _profile!.posts.where((p) => p.id != postId).toList();
      _profile = _profile!.copyWith(
        posts: updatedPosts,
        postCount: _profile!.postCount > 0 ? _profile!.postCount - 1 : 0,
      );
      notifyListeners();
    }
  }

  Future<bool?> toggleFollow({
    required String targetUserId,
    required String currentUserId,
  }) async {
    try {
      final response = await _apiClient.post(
        ApiConstants.toggleFollow,
        body: {
          'follower_id': currentUserId,
          'following_id': targetUserId,
        },
      );

      final isFollowing =
          response['is_following'] ?? (response['status'] == 'followed');

      if (_profile != null && _profile!.id == targetUserId) {
        final newFollowersCount = isFollowing
            ? _profile!.followersCount + 1
            : (_profile!.followersCount > 0 ? _profile!.followersCount - 1 : 0);
        final isMutual = isFollowing && _profile!.isFollowedBy;

        _profile = _profile!.copyWith(
          isFollowing: isFollowing,
          followersCount: newFollowersCount,
          isMutual: isMutual,
        );
        notifyListeners();
      }

      return isFollowing;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchFollowList({
    required String userId,
    required String type,
    required String currentUserId,
  }) async {
    try {
      final response = await _apiClient.get(
        '${ApiConstants.followsList}?user_id=$userId&type=$type&current_user_id=$currentUserId',
      );
      final List data = response['data'] ?? [];
      return data
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (e) {
      debugPrint('Error fetching follow list: $e');
      return [];
    }
  }
}

