class ShortVideoModel {
  final String id;
  final String videoUrl;
  final String thumbnailUrl;
  final String caption;
  final List<String> hashtags;
  final String audioTitle;
  final String audioAuthor;
  final int creatorId;
  final String creatorName;
  final String creatorUsername;
  final String? creatorAvatar;
  final bool isFollowing;
  final int likesCount;
  final int commentsCount;
  final int sharesCount;
  final bool isLiked;
  final bool isBookmarked;

  ShortVideoModel({
    required this.id,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.caption,
    this.hashtags = const [],
    required this.audioTitle,
    required this.audioAuthor,
    required this.creatorId,
    required this.creatorName,
    required this.creatorUsername,
    this.creatorAvatar,
    this.isFollowing = false,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.sharesCount = 0,
    this.isLiked = false,
    this.isBookmarked = false,
  });

  ShortVideoModel copyWith({
    String? id,
    String? videoUrl,
    String? thumbnailUrl,
    String? caption,
    List<String>? hashtags,
    String? audioTitle,
    String? audioAuthor,
    int? creatorId,
    String? creatorName,
    String? creatorUsername,
    String? creatorAvatar,
    bool? isFollowing,
    int? likesCount,
    int? commentsCount,
    int? sharesCount,
    bool? isLiked,
    bool? isBookmarked,
  }) {
    return ShortVideoModel(
      id: id ?? this.id,
      videoUrl: videoUrl ?? this.videoUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      caption: caption ?? this.caption,
      hashtags: hashtags ?? this.hashtags,
      audioTitle: audioTitle ?? this.audioTitle,
      audioAuthor: audioAuthor ?? this.audioAuthor,
      creatorId: creatorId ?? this.creatorId,
      creatorName: creatorName ?? this.creatorName,
      creatorUsername: creatorUsername ?? this.creatorUsername,
      creatorAvatar: creatorAvatar ?? this.creatorAvatar,
      isFollowing: isFollowing ?? this.isFollowing,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      sharesCount: sharesCount ?? this.sharesCount,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}

