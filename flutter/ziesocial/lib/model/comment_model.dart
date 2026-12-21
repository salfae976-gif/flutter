import 'package:ziesocial/model/post_model.dart';

class CommentModel {
  final String id;
  final String postId;
  final String? parentId;
  final String? replyToUsername;
  final String text;
  final String? createDate;
  final AuthorModel? author;

  CommentModel({
    required this.id,
    required this.postId,
    this.parentId,
    this.replyToUsername,
    required this.text,
    this.createDate,
    this.author,
  });

  bool get isReply => parentId != null && parentId!.isNotEmpty;

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      parentId: json['parent_id']?.toString(),
      replyToUsername: json['reply_to_username']?.toString(),
      text: json['text']?.toString() ?? '',
      createDate: json['create_date']?.toString(),
      author: json['author'] != null && json['author'] is Map<String, dynamic>
          ? AuthorModel.fromJson(json['author'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'parent_id': parentId,
      'reply_to_username': replyToUsername,
      'text': text,
      'create_date': createDate,
      'author': author?.toJson(),
    };
  }
}
