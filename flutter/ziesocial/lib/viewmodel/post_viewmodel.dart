import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/post_model.dart';

class PostViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  PostViewModel(this._apiClient);

  List<PostModel> _posts = [];
  final Set<String> _savedPostIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<PostModel> get posts => _posts;
  Set<String> get savedPostIds => _savedPostIds;
  List<PostModel> get savedPosts =>
      _posts.where((p) => _savedPostIds.contains(p.id)).toList();
  List<PostModel> get repostedPosts =>
      _posts.where((p) => p.isReposted).toList();
  bool isSaved(String postId) => _savedPostIds.contains(postId);

  void toggleSave(String postId) {
    if (_savedPostIds.contains(postId)) {
      _savedPostIds.remove(postId);
    } else {
      _savedPostIds.add(postId);
    }
    notifyListeners();
  }

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get isEmpty => !_isLoading && _posts.isEmpty;

  Future<void> fetchPosts({String? userId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final url = (userId != null && userId.isNotEmpty)
          ? '${ApiConstants.readPosts}?user_id=$userId'
          : ApiConstants.readPosts;

      final response = await _apiClient.get(url);

      if (response.containsKey('data') && response['data'] is List) {
        final List<dynamic> data = response['data'];
        _posts = data
            .map((item) => PostModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        _posts = [];
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshPosts({String? userId}) async {
    await fetchPosts(userId: userId);
  }

  Future<bool> toggleLike({
    required String postId,
    required String userId,
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) return false;

    final currentPost = _posts[index];
    final bool willLike = !currentPost.isLiked;
    final int newLikeCount = willLike
        ? currentPost.likeCount + 1
        : (currentPost.likeCount > 0 ? currentPost.likeCount - 1 : 0);

    // Optimistic Update: respon instan pada UI
    _posts[index] = currentPost.copyWith(
      isLiked: willLike,
      likeCount: newLikeCount,
    );
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.toggleLike,
        body: {
          'user_id': userId,
          'post_id': postId,
        },
      );

      final status = response['status'];
      final bool serverLiked = status == 'liked';

      if (_posts[index].isLiked != serverLiked) {
        _posts[index] = _posts[index].copyWith(
          isLiked: serverLiked,
          likeCount: serverLiked
              ? currentPost.likeCount + 1
              : (currentPost.likeCount > 0 ? currentPost.likeCount - 1 : 0),
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      // Rollback jika terjadi error
      _posts[index] = currentPost;
      notifyListeners();
      return false;
    }
  }

  Future<bool?> toggleRepost({
    required String postId,
    required String userId,
  }) async {
    final index = _posts.indexWhere((p) => p.id == postId);
    final PostModel? currentPost = index != -1 ? _posts[index] : null;

    if (currentPost != null) {
      final bool willRepost = !currentPost.isReposted;
      final int newCount = willRepost
          ? currentPost.repostCount + 1
          : (currentPost.repostCount > 0 ? currentPost.repostCount - 1 : 0);

      _posts[index] = currentPost.copyWith(
        isReposted: willRepost,
        repostCount: newCount,
      );
      notifyListeners();
    }

    try {
      final response = await _apiClient.post(
        ApiConstants.toggleRepost,
        body: {
          'user_id': userId,
          'post_id': postId,
        },
      );

      final bool serverReposted =
          response['is_reposted'] == true || response['status'] == 'reposted';
      final int? serverCount =
          int.tryParse(response['repost_count']?.toString() ?? '');

      if (index != -1 && index < _posts.length) {
        _posts[index] = _posts[index].copyWith(
          isReposted: serverReposted,
          repostCount: serverCount ?? _posts[index].repostCount,
        );
        notifyListeners();
      }

      return serverReposted;
    } catch (e) {
      if (currentPost != null && index != -1 && index < _posts.length) {
        _posts[index] = currentPost;
        notifyListeners();
      }
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    }
  }

  Future<bool> updatePost({
    required String postId,
    required String userId,
    required String caption,
    String? newImagePath,
  }) async {
    try {
      Map<String, dynamic> response;
      if (newImagePath != null && newImagePath.isNotEmpty) {
        response = await _apiClient.upload(
          ApiConstants.updatePost,
          filePath: newImagePath,
          fieldName: 'image',
          fields: {
            'post_id': postId,
            'user_id': userId,
            'caption': caption,
          },
        );
      } else {
        response = await _apiClient.post(
          ApiConstants.updatePost,
          body: {
            'post_id': postId,
            'user_id': userId,
            'caption': caption,
          },
        );
      }

      final index = _posts.indexWhere((p) => p.id == postId);
      if (index != -1) {
        final updatedPostData = response['post'];
        _posts[index] = _posts[index].copyWith(
          caption: caption,
          image: updatedPostData?['image'] ?? _posts[index].image,
        );
        notifyListeners();
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void incrementCommentCount(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1) {
      _posts[index] = _posts[index].copyWith(
        commentCount: _posts[index].commentCount + 1,
      );
      notifyListeners();
    }
  }

  void decrementCommentCount(String postId) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index != -1 && _posts[index].commentCount > 0) {
      _posts[index] = _posts[index].copyWith(
        commentCount: _posts[index].commentCount - 1,
      );
      notifyListeners();
    }
  }

  Future<bool> deletePost({
    required String postId,
    required String userId,
  }) async {
    try {
      await _apiClient.post(
        ApiConstants.deletePost,
        body: {
          'post_id': postId,
          'user_id': userId,
        },
      );

      _posts.removeWhere((p) => p.id == postId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleFollow({
    required String targetUserId,
    required String currentUserId,
  }) async {
    final previousStates = <int, PostModel>{};
    bool? willFollow;

    for (int i = 0; i < _posts.length; i++) {
      if (_posts[i].author?.id == targetUserId) {
        previousStates[i] = _posts[i];
        final currentFollowing = _posts[i].author?.isFollowing ?? false;
        willFollow ??= !currentFollowing;

        _posts[i] = _posts[i].copyWith(
          author: _posts[i].author?.copyWith(isFollowing: willFollow),
        );
      }
    }

    if (willFollow == null) return false;

    // Optimistic UI update
    notifyListeners();

    try {
      final response = await _apiClient.post(
        ApiConstants.toggleFollow,
        body: {
          'follower_id': currentUserId,
          'following_id': targetUserId,
        },
      );

      final bool isFollowing =
          response['is_following'] ?? (response['status'] == 'followed');

      for (int i = 0; i < _posts.length; i++) {
        if (_posts[i].author?.id == targetUserId) {
          _posts[i] = _posts[i].copyWith(
            author: _posts[i].author?.copyWith(isFollowing: isFollowing),
          );
        }
      }
      notifyListeners();

      return true;
    } catch (e) {
      previousStates.forEach((index, originalPost) {
        _posts[index] = originalPost;
      });
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }
}
