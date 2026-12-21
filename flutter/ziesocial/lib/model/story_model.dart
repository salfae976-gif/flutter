class TaggedUser {
  final String id;
  final String username;
  final String name;

  const TaggedUser({
    required this.id,
    required this.username,
    required this.name,
  });
}

class StoryItem {
  final String id;
  final String mediaUrl;
  final bool isVideo;
  final String? caption;
  final DateTime timestamp;
  final List<TaggedUser> taggedUsers;

  StoryItem({
    required this.id,
    required this.mediaUrl,
    this.isVideo = false,
    this.caption,
    required this.timestamp,
    this.taggedUsers = const [],
  });
}

class UserStory {
  final int userId;
  final String username;
  final String name;
  final String? avatar;
  final bool hasUnviewed;
  final bool isOnline;
  final List<StoryItem> stories;

  UserStory({
    required this.userId,
    required this.username,
    required this.name,
    this.avatar,
    this.hasUnviewed = true,
    this.isOnline = false,
    required this.stories,
  });
}
