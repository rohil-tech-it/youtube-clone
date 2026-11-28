// admin_stats.dart
import '../../data/video_model.dart';
import 'app_user.dart';

class BarItem {
  final String label;
  final int value;
  const BarItem(this.label, this.value);
}

class AdminStats {
  final int users, newUsers, videos, shorts, views, likes, hidden, comments;
  final List<DateTime> days;
  final List<int> uploads7d;
  final List<BarItem> categories;
  final List<Video> top;
  final List<AppUser> recentUsers;

  const AdminStats({
    required this.users,
    required this.newUsers,
    required this.videos,
    required this.shorts,
    required this.views,
    required this.likes,
    required this.hidden,
    this.comments = 0,
    required this.days,
    required this.uploads7d,
    required this.categories,
    required this.top,
    required this.recentUsers,
  });

  int get totalContent => videos + shorts;
  int get avgViews => totalContent == 0 ? 0 : (views / totalContent).round();

  factory AdminStats.from(List<Video> vs, List<AppUser> us, {int comments = 0}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    final uploads = [
      for (final d in days)
        vs.where((v) => v.createdAt.year == d.year && v.createdAt.month == d.month && v.createdAt.day == d.day).length
    ];

    final cat = <String, int>{};
    for (final v in vs) {
      cat[v.category] = (cat[v.category] ?? 0) + 1;
    }
    final cats = cat.entries.map((e) => BarItem(e.key, e.value)).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final top = List<Video>.of(vs)..sort((a, b) => b.views.compareTo(a.views));
    final recent = List<AppUser>.of(us)
      ..sort((a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0)
          .compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0));
    final weekAgo = now.subtract(const Duration(days: 7));

    return AdminStats(
      users: us.length,
      newUsers: us.where((u) => u.createdAt != null && u.createdAt!.isAfter(weekAgo)).length,
      videos: vs.where((v) => !v.isShort).length,
      shorts: vs.where((v) => v.isShort).length,
      views: vs.fold(0, (a, b) => a + b.views),
      likes: vs.fold(0, (a, b) => a + b.likes),
      hidden: vs.where((v) => v.visibility != 'Public').length,
      comments: comments,
      days: days,
      uploads7d: uploads,
      categories: cats,
      top: top.take(5).toList(),
      recentUsers: recent.take(5).toList(),
    );
  }
}