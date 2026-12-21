import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/post_model.dart';

class UserProfileModel {
  final String id;
  final String username;
  final String name;
  final String email;
  final String? avatar;
  final String bio;
  final int postCount;
  final int followersCount;
  final int followingCount;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool isMutual;
  final bool isOnline;
  final List<PostModel> posts;

  UserProfileModel({
    required this.id,
    required this.username,
    required this.name,
    required this.email,
    this.avatar,
    this.bio = '',
    this.postCount = 0,
    this.followersCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
    this.isFollowedBy = false,
    this.isMutual = false,
    this.isOnline = false,
    this.posts = const [],
  });

  String get avatarUrl => ApiConstants.getImageUrl(avatar);

  UserProfileModel copyWith({
    String? id,
    String? username,
    String? name,
    String? email,
    String? avatar,
    String? bio,
    int? postCount,
    int? followersCount,
    int? followingCount,
    bool? isFollowing,
    bool? isFollowedBy,
    bool? isMutual,
    bool? isOnline,
    List<PostModel>? posts,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      email: email ?? this.email,
      avatar: avatar ?? this.avatar,
      bio: bio ?? this.bio,
      postCount: postCount ?? this.postCount,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      isFollowing: isFollowing ?? this.isFollowing,
      isFollowedBy: isFollowedBy ?? this.isFollowedBy,
      isMutual: isMutual ?? this.isMutual,
      isOnline: isOnline ?? this.isOnline,
      posts: posts ?? this.posts,
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final userData = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : json;

    final List<dynamic> rawPosts = (json['posts'] is List) ? json['posts'] : [];

    final isFollowing = userData['is_following'] == true ||
        userData['is_following'] == 1 ||
        userData['is_following'] == '1';
    final isFollowedBy = userData['is_followed_by'] == true ||
        userData['is_followed_by'] == 1 ||
        userData['is_followed_by'] == '1';
    final isMutual = userData['is_mutual'] == true ||
        userData['is_mutual'] == 1 ||
        userData['is_mutual'] == '1' ||
        (isFollowing && isFollowedBy);

    return UserProfileModel(
      id: userData['id']?.toString() ?? '',
      username: userData['username']?.toString() ?? '',
      name: userData['name']?.toString() ?? '',
      email: userData['email']?.toString() ?? '',
      avatar: userData['avatar']?.toString(),
      bio: userData['bio']?.toString() ?? '',
      postCount: int.tryParse(userData['post_count']?.toString() ?? '') ?? 0,
      followersCount:
          int.tryParse(userData['followers_count']?.toString() ?? '') ?? 0,
      followingCount:
          int.tryParse(userData['following_count']?.toString() ?? '') ?? 0,
      isFollowing: isFollowing,
      isFollowedBy: isFollowedBy,
      isMutual: isMutual,
      isOnline: userData['is_online'] == true ||
          userData['is_online'] == 1 ||
          userData['is_online'] == '1',
      posts: rawPosts
          .map((item) => PostModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}
