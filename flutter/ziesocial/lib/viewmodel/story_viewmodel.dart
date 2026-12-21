import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/story_model.dart';

class StoryViewModel extends ChangeNotifier {
  List<UserStory> _userStories = [];
  String _myNote = '';
  final Map<int, String> _notesByUserId = {};

  List<UserStory> get userStories => _userStories;
  String get myNote => _myNote;
  String? noteForUser(int userId) => _notesByUserId[userId];

  void setMyNote(String note) {
    _myNote = note.trim();
    notifyListeners();
  }

  StoryViewModel() {
    _loadInitialStories();
  }

  void _loadInitialStories() {
    _userStories = [
      UserStory(
        userId: 605,
        username: 'hendra_vespa',
        name: 'Hendra Wijaya',
        avatar: 'uploads/avatars/classic_hendra.jpg',
        hasUnviewed: true,
        isOnline: false,
        stories: [
          StoryItem(
            id: 's_605_1',
            mediaUrl: ApiConstants.getImageUrl('uploads/posts/classic_car.jpg'),
            caption: 'Jalan pagi santai bersama mobil klasik sebelum kota ramai.',
            timestamp: DateTime.now().subtract(const Duration(minutes: 25)),
            taggedUsers: const [
              TaggedUser(
                  id: '606',
                  username: 'melati_pustaka',
                  name: 'Melati Anggraini'),
            ],
          ),
        ],
      ),
      UserStory(
        userId: 606,
        username: 'melati_pustaka',
        name: 'Melati Anggraini',
        avatar: 'uploads/avatars/classic_melati.jpg',
        hasUnviewed: true,
        isOnline: false,
        stories: [
          StoryItem(
            id: 's_606_1',
            mediaUrl:
                ApiConstants.getImageUrl('uploads/posts/classic_antik.jpg'),
            caption: 'Mengetik catatan sore di mesin tik tua dan buku arsip.',
            timestamp: DateTime.now().subtract(const Duration(hours: 1)),
            taggedUsers: const [
              TaggedUser(
                  id: '605', username: 'hendra_vespa', name: 'Hendra Wijaya'),
            ],
          ),
        ],
      ),
      UserStory(
        userId: 607,
        username: 'bayu_analog',
        name: 'Bayu Kurniawan',
        avatar: 'uploads/avatars/classic_bayu.jpg',
        hasUnviewed: true,
        isOnline: false,
        stories: [
          StoryItem(
            id: 's_607_1',
            mediaUrl:
                ApiConstants.getImageUrl('uploads/posts/classic_camera.jpg'),
            caption: 'Menyiapkan rol film baru untuk memotret arsitektur lama.',
            timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          ),
        ],
      ),
      UserStory(
        userId: 608,
        username: 'citra_antik',
        name: 'Citra Lestari',
        avatar: 'uploads/avatars/classic_citra.jpg',
        hasUnviewed: true,
        isOnline: false,
        stories: [
          StoryItem(
            id: 's_608_1',
            mediaUrl:
                ApiConstants.getImageUrl('uploads/posts/classic_watch.jpg'),
            caption: 'Koleksi jam antik dan barang klasik di sudut ruang.',
            timestamp: DateTime.now().subtract(const Duration(hours: 3)),
          ),
        ],
      ),
    ];
    _notesByUserId[605] = 'haloo';
    _notesByUserId[606] = 'lagi ngopi';
    notifyListeners();
  }

  void markStoryAsViewed(int userId) {
    final index = _userStories.indexWhere((u) => u.userId == userId);
    if (index != -1) {
      final story = _userStories[index];
      _userStories[index] = UserStory(
        userId: story.userId,
        username: story.username,
        name: story.name,
        avatar: story.avatar,
        hasUnviewed: false,
        isOnline: false,
        stories: story.stories,
      );
      notifyListeners();
    }
  }

  void addUserStory(
    StoryItem item,
    int userId,
    String username,
    String name, {
    String? avatar,
  }) {
    final index = _userStories.indexWhere((u) => u.userId == userId);
    if (index != -1) {
      _userStories[index].stories.insert(0, item);
      final old = _userStories[index];
      _userStories[index] = UserStory(
        userId: old.userId,
        username: old.username,
        name: old.name,
        avatar: avatar ?? old.avatar,
        hasUnviewed: true,
        isOnline: false,
        stories: old.stories,
      );
    } else {
      _userStories.insert(
        0,
        UserStory(
          userId: userId,
          username: username,
          name: name,
          avatar: avatar,
          hasUnviewed: true,
          isOnline: false,
          stories: [item],
        ),
      );
    }
    notifyListeners();
  }

  void syncUserProfile({
    required int userId,
    String? avatar,
    String? name,
    String? username,
  }) {
    final index = _userStories.indexWhere((u) => u.userId == userId);
    if (index != -1) {
      final old = _userStories[index];
      _userStories[index] = UserStory(
        userId: old.userId,
        username: username ?? old.username,
        name: name ?? old.name,
        avatar: (avatar != null && avatar.isNotEmpty) ? avatar : old.avatar,
        hasUnviewed: old.hasUnviewed,
        isOnline: old.isOnline,
        stories: old.stories,
      );
      notifyListeners();
    }
  }
}
