import 'package:flutter/foundation.dart';
import 'package:ziesocial/core/contants.dart';
import 'package:ziesocial/model/short_video_model.dart';

class ShortsViewModel extends ChangeNotifier {
  List<ShortVideoModel> _videos = [];
  int _currentIndex = 0;
  final bool _isLoading = false;

  List<ShortVideoModel> get videos => _videos;
  int get currentIndex => _currentIndex;
  bool get isLoading => _isLoading;

  ShortsViewModel() {
    _loadInitialVideos();
  }

  void _loadInitialVideos() {
    _videos = [
      ShortVideoModel(
        id: 'short_1',
        videoUrl:
            'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
        thumbnailUrl:
            ApiConstants.getImageUrl('uploads/posts/classic_camera.jpg'),
        caption:
            'Membersihkan lensa manual 35mm sebelum memotret jalanan kota tua dengan film negatif #analog #vintage #klasik',
        hashtags: ['#analog', '#vintage', '#klasik'],
        audioTitle: '35mm Shutter Click - Original Audio',
        audioAuthor: 'Galih Mahendra',
        creatorId: 601,
        creatorName: 'Galih Mahendra',
        creatorUsername: 'galih_retro',
        creatorAvatar:
            ApiConstants.getImageUrl('uploads/avatars/classic_galih.jpg'),
        likesCount: 4120,
        commentsCount: 142,
        sharesCount: 84,
        isFollowing: false,
      ),
      ShortVideoModel(
        id: 'short_2',
        videoUrl:
            'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
        thumbnailUrl:
            ApiConstants.getImageUrl('uploads/posts/classic_retro.jpg'),
        caption:
            'Menyusuri kawasan arsitektur kolonial di pagi berkabut bersama mobil klasik #arsitektur #vintage #retro',
        hashtags: ['#arsitektur', '#vintage', '#retro'],
        audioTitle: 'Old Town Morning Jazz',
        audioAuthor: 'Ratna Wulandari',
        creatorId: 602,
        creatorName: 'Ratna Wulandari',
        creatorUsername: 'ratna_arsip',
        creatorAvatar:
            ApiConstants.getImageUrl('uploads/avatars/classic_ratna.jpg'),
        likesCount: 5340,
        commentsCount: 187,
        sharesCount: 112,
        isFollowing: false,
      ),
      ShortVideoModel(
        id: 'short_3',
        videoUrl:
            'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyBlazes.mp4',
        thumbnailUrl:
            ApiConstants.getImageUrl('uploads/posts/classic_vinyl.jpg'),
        caption:
            'Menurunkan jarum turntable di piringan hitam jazz tahun 70-an untuk menemani sore yang tenang #vinyl #jazz #klasik',
        hashtags: ['#vinyl', '#jazz', '#klasik'],
        audioTitle: 'Warm Vinyl Crackle Loop',
        audioAuthor: 'Danu Prasetyo',
        creatorId: 603,
        creatorName: 'Danu Prasetyo',
        creatorUsername: 'danu_vinyl',
        creatorAvatar:
            ApiConstants.getImageUrl('uploads/avatars/classic_danu.jpg'),
        likesCount: 4890,
        commentsCount: 165,
        sharesCount: 95,
        isFollowing: false,
      ),
      ShortVideoModel(
        id: 'short_4',
        videoUrl:
            'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4',
        thumbnailUrl:
            ApiConstants.getImageUrl('uploads/posts/classic_watch.jpg'),
        caption:
            'Detail gerakan jarum detik pada jam mekanik manual klasik tanpa baterai #klasik #vintage #horology',
        hashtags: ['#klasik', '#vintage', '#horology'],
        audioTitle: 'Mechanical Tick Ambience',
        audioAuthor: 'Indah Permata',
        creatorId: 604,
        creatorName: 'Indah Permata',
        creatorUsername: 'indah_klasik',
        creatorAvatar:
            ApiConstants.getImageUrl('uploads/avatars/classic_indah.jpg'),
        likesCount: 3760,
        commentsCount: 118,
        sharesCount: 64,
        isFollowing: false,
      ),
    ];
    notifyListeners();
  }

  void setCurrentIndex(int index) {
    if (_currentIndex != index) {
      _currentIndex = index;
      notifyListeners();
    }
  }

  void toggleLike(String videoId) {
    final index = _videos.indexWhere((v) => v.id == videoId);
    if (index != -1) {
      final video = _videos[index];
      final newIsLiked = !video.isLiked;
      final newCount = newIsLiked ? video.likesCount + 1 : video.likesCount - 1;
      _videos[index] = video.copyWith(
        isLiked: newIsLiked,
        likesCount: newCount < 0 ? 0 : newCount,
      );
      notifyListeners();
    }
  }

  void toggleBookmark(String videoId) {
    final index = _videos.indexWhere((v) => v.id == videoId);
    if (index != -1) {
      final video = _videos[index];
      _videos[index] = video.copyWith(
        isBookmarked: !video.isBookmarked,
      );
      notifyListeners();
    }
  }

  void toggleFollow(int creatorId) {
    for (int i = 0; i < _videos.length; i++) {
      if (_videos[i].creatorId == creatorId) {
        _videos[i] = _videos[i].copyWith(
          isFollowing: !_videos[i].isFollowing,
        );
      }
    }
    notifyListeners();
  }

  void addVideo(ShortVideoModel video) {
    _videos.insert(0, video);
    notifyListeners();
  }
}
