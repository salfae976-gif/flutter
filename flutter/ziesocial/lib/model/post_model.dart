import 'package:ziesocial/core/contants.dart';

class AuthorModel {
  final String id;
  final String username;
  final String name;
  final String? avatar;
  final bool isFollowing;
  final bool isOnline;

  AuthorModel({
    required this.id,
    required this.username,
    required this.name,
    this.avatar,
    this.isFollowing = false,
    this.isOnline = false,
  });

  AuthorModel copyWith({
    String? id,
    String? username,
    String? name,
    String? avatar,
    bool? isFollowing,
    bool? isOnline,
  }) {
    return AuthorModel(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      avatar: avatar ?? this.avatar,
      isFollowing: isFollowing ?? this.isFollowing,
      isOnline: isOnline ?? this.isOnline,
    );
  }

  factory AuthorModel.fromJson(Map<String, dynamic> json) {
    return AuthorModel(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: json['avatar']?.toString(),
      isFollowing: json['is_following'] == true ||
          json['is_following'] == 1 ||
          json['is_following'] == '1',
      isOnline: json['is_online'] == true ||
          json['is_online'] == 1 ||
          json['is_online'] == '1',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'name': name,
      'avatar': avatar,
      'is_following': isFollowing,
      'is_online': isOnline,
    };
  }

  String get avatarUrl => ApiConstants.getImageUrl(avatar);
}

class PostModel {
  final String id;
  final String caption;
  final String? image;
  final String? createDate;
  final String? updatedDate;
  final AuthorModel? author;
  final int likeCount;
  final int commentCount;
  final int repostCount;
  final bool isLiked;
  final bool isReposted;

  PostModel({
    required this.id,
    required this.caption,
    this.image,
    this.createDate,
    this.updatedDate,
    this.author,
    this.likeCount = 0,
    this.commentCount = 0,
    this.repostCount = 0,
    this.isLiked = false,
    this.isReposted = false,
  });

  PostModel copyWith({
    String? id,
    String? caption,
    String? image,
    String? createDate,
    String? updatedDate,
    AuthorModel? author,
    int? likeCount,
    int? commentCount,
    int? repostCount,
    bool? isLiked,
    bool? isReposted,
  }) {
    return PostModel(
      id: id ?? this.id,
      caption: caption ?? this.caption,
      image: image ?? this.image,
      createDate: createDate ?? this.createDate,
      updatedDate: updatedDate ?? this.updatedDate,
      author: author ?? this.author,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      repostCount: repostCount ?? this.repostCount,
      isLiked: isLiked ?? this.isLiked,
      isReposted: isReposted ?? this.isReposted,
    );
  }

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: json['id']?.toString() ?? '',
      caption: json['caption']?.toString() ?? '',
      image: json['image']?.toString(),
      createDate: json['create_date']?.toString(),
      updatedDate: json['updated_date']?.toString(),
      author: json['author'] != null && json['author'] is Map<String, dynamic>
          ? AuthorModel.fromJson(json['author'])
          : null,
      likeCount: int.tryParse(json['like_count']?.toString() ?? '') ?? 0,
      commentCount: int.tryParse(json['comment_count']?.toString() ?? '') ?? 0,
      repostCount: int.tryParse(json['repost_count']?.toString() ?? '') ?? 0,
      isLiked: json['is_liked'] == true ||
          json['is_liked'] == 1 ||
          json['is_liked'] == '1',
      isReposted: json['is_reposted'] == true ||
          json['is_reposted'] == 1 ||
          json['is_reposted'] == '1',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'caption': caption,
      'image': image,
      'create_date': createDate,
      'updated_date': updatedDate,
      'author': author?.toJson(),
      'like_count': likeCount,
      'comment_count': commentCount,
      'repost_count': repostCount,
      'is_liked': isLiked,
      'is_reposted': isReposted,
    };
  }

  String get imageUrl => ApiConstants.getImageUrl(image);
}

