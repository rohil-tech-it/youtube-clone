import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/api_config.dart';

class Video {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String thumbUrl;

  final String channelId;
  final String channelName;
  final String channelAvatar;

  final String category;
  final String duration;
  final String visibility;

  final int views;
  final int likes;

  final bool isShort;
  final DateTime createdAt;

  /// checking | ready | limited | rejected | review  (old videos have none = ready)
  final String status;
  final bool ageRestricted;
  final String limitedReason;
  final String rejectReason;

  const Video({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.thumbUrl,
    required this.channelId,
    required this.channelName,
    required this.channelAvatar,
    required this.category,
    required this.duration,
    required this.visibility,
    required this.views,
    required this.likes,
    required this.isShort,
    required this.createdAt,
    this.status = 'ready',
    this.ageRestricted = false,
    this.limitedReason = '',
    this.rejectReason = '',
  });

  factory Video.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final Map<String, dynamic> m = d.data() ?? {};

    // Read video URL and correct local/backend IP.
    final String rawVideoUrl = (m['videoUrl'] as String?) ?? '';
    final String rawThumbUrl = (m['thumbUrl'] as String?) ?? '';

    return Video(
      id: d.id,
      title: (m['title'] as String?) ?? '',
      description: (m['description'] as String?) ?? '',
      videoUrl: rawVideoUrl.isNotEmpty ? ApiConfig.fix(rawVideoUrl) : '',
      thumbUrl: rawThumbUrl.isNotEmpty ? ApiConfig.fix(rawThumbUrl) : '',
      channelId: (m['channelId'] as String?) ?? '',
      channelName: (m['channelName'] as String?) ?? 'Unknown',
      channelAvatar: (m['channelAvatar'] as String?) ?? '',
      category: (m['category'] as String?) ?? 'All',
      duration: (m['duration'] as String?) ?? '',
      visibility: (m['visibility'] as String?) ?? 'Public',
      views: (m['views'] as num?)?.toInt() ?? 0,
      likes: (m['likes'] as num?)?.toInt() ?? 0,
      isShort: (m['isShort'] as bool?) ?? false,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: (m['status'] as String?) ?? 'ready',
      ageRestricted: (m['ageRestricted'] as bool?) ?? false,
      limitedReason: (m['limitedReason'] as String?) ?? '',
      rejectReason: (m['rejectReason'] as String?) ?? '',
    );
  }
}