import 'package:flutter/foundation.dart';

import '../../data/video_model.dart';

/// In-memory "play next" queue.
/// Videos in this list are played before the normal Up next list.
class QueueService extends ChangeNotifier {
  QueueService._();
  static final QueueService instance = QueueService._();

  final List<Video> items = [];

  bool contains(String id) => items.any((v) => v.id == id);

  /// Plays right after the current video.
  void playNext(Video v) {
    items.removeWhere((e) => e.id == v.id);
    items.insert(0, v);
    notifyListeners();
  }

  void add(Video v) {
    if (contains(v.id)) return;
    items.add(v);
    notifyListeners();
  }

  void setQueue(List<Video> list) {
    items
      ..clear()
      ..addAll(list);
    notifyListeners();
  }

  void remove(String id) {
    final before = items.length;
    items.removeWhere((v) => v.id == id);
    if (items.length != before) notifyListeners();
  }

  void clear() {
    if (items.isEmpty) return;
    items.clear();
    notifyListeners();
  }
}