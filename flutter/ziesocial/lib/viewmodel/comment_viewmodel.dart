import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/core/network.dart';
import 'package:ziesocial/model/comment_model.dart';

class CommentViewModel extends ChangeNotifier {
  final ApiClient _apiClient;

  CommentViewModel(this._apiClient);

  List<CommentModel> _comments = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;
  String? _currentPostId;

  List<CommentModel> get comments => _comments;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;
  String? get currentPostId => _currentPostId;

  Future<void> fetchComments(String postId) async {
    _currentPostId = postId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiClient.get(
        '${ApiConstants.getComments}?post_id=$postId',
      );

      if (response.containsKey('data') && response['data'] is List) {
        final List<dynamic> data = response['data'];
        _comments = data
            .map((item) =>
                CommentModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      } else {
        _comments = [];
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addComment({
    required String postId,
    required String userId,
    required String text,
    String? parentId,
  }) async {
    if (text.trim().isEmpty) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'post_id': postId,
        'user_id': userId,
        'text': text.trim(),
      };
      if (parentId != null && parentId.isNotEmpty) {
        body['parent_id'] = parentId;
      }

      final response = await _apiClient.post(
        ApiConstants.addComment,
        body: body,
      );

      if (response.containsKey('comment') && response['comment'] != null) {
        await fetchComments(postId);
      } else {
        await fetchComments(postId);
      }

      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<bool> deleteComment({
    required String commentId,
    required String userId,
  }) async {
    try {
      await _apiClient.post(
        ApiConstants.deleteComment,
        body: {
          'comment_id': commentId,
          'user_id': userId,
        },
      );

      _comments.removeWhere((c) => c.id == commentId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _comments = [];
    _currentPostId = null;
    _errorMessage = null;
    _isLoading = false;
    _isSending = false;
    notifyListeners();
  }
}

