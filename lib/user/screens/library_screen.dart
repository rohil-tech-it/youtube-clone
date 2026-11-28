import 'package:flutter/material.dart';

import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../../core/widgets/states.dart';
import '../widgets/video_card.dart';
import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../core/widgets/thumb_image.dart';
import 'video_player_screen.dart';

/// kind: mine | liked | saved | history
class LibraryScreen extends StatefulWidget {
  final String title, kind;
  const LibraryScreen({super.key, required this.title, required this.kind});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final Stream<List<Video>> _mine = VideoService.channel(
    VideoService.uid,
    includePrivate: true,
  );
  late final Stream<List<String>> _ids = VideoService.markedIds(widget.kind);
  late final Stream<List<Video>> _all = VideoService.all();
  late final Stream<List<Video>> _history = VideoService.history();

  // Helper to group videos by Date for History
  Map<String, List<Video>> _groupByDate(List<Video> videos) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final Map<String, List<Video>> groups = {};

    for (final v in videos) {
      final date = v.createdAt;
      String key;
      if (date.isAfter(today)) {
        key = 'Today';
      } else if (date.isAfter(yesterday) && date.isBefore(today)) {
        key = 'Yesterday';
      } else {
        final months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        key = '${months[date.month - 1]} ${date.day}';
      }
      if (groups[key] == null) groups[key] = [];
      groups[key]!.add(v);
    }
    return groups;
  }

  // 1. Grid List (For Your videos, Liked, Saved)
  Widget _gridList(BuildContext context, List<Video> list) {
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.video_library_outlined,
        title: '${widget.title} is empty',
        subtitle: 'Videos you add will appear here.',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount = 1;
        if (constraints.maxWidth > 900) {
          crossAxisCount = 3;
        } else if (constraints.maxWidth > 600) {
          crossAxisCount = 2;
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: constraints.maxWidth > 600 ? 1.1 : 1.25,
              ),
              itemCount: list.length,
              itemBuilder: (_, i) => VideoCard(video: list[i]),
            ),
          ),
        );
      },
    );
  }

  // 2. History List View (YouTube Style)
  Widget _historyList(List<Video> list) {
    if (list.isEmpty) {
      return const EmptyState(
        icon: Icons.history_rounded,
        title: 'No watch history',
        subtitle: 'Videos you watch will appear here.',
      );
    }

    final groups = _groupByDate(list);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            // Clear history button
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _showClearDialog(context),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                label: const Text('Clear all watch history'),
              ),
            ),
            const SizedBox(height: 10),

            // Date Groups
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              for (final v in entry.value) _HistoryTile(video: v),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }

  void _showClearDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear watch history?'),
        content: const Text('Your watch history will be cleared.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              VideoService.clearHistory();
              Navigator.pop(ctx);
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == 'history') {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: StreamBuilder<List<Video>>(
          stream: _history,
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('Error loading history'));
            if (!s.hasData) return const LoadingView();
            return _historyList(s.data!);
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: widget.kind == 'mine'
          ? StreamBuilder<List<Video>>(
              stream: _mine,
              builder: (context, s) =>
                  s.hasData ? _gridList(context, s.data!) : const LoadingView(),
            )
          : StreamBuilder<List<String>>(
              stream: _ids,
              builder: (context, idSnap) => StreamBuilder<List<Video>>(
                stream: _all,
                builder: (context, vSnap) {
                  if (!idSnap.hasData || !vSnap.hasData)
                    return const LoadingView();
                  final m = {for (final v in vSnap.data!) v.id: v};
                  return _gridList(context, [
                    for (final id in idSnap.data!)
                      if (m[id] != null) m[id]!,
                  ]);
                },
              ),
            ),
    );
  }
}

// Custom tile for History List
class _HistoryTile extends StatelessWidget {
  final Video video;
  const _HistoryTile({required this.video});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => VideoPlayerScreen(video: video)),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 160,
                height: 90,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ThumbImage(url: video.thumbUrl),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          video.duration,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    video.channelName,
                    style: TextStyle(color: context.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${fmtCount(video.views)} views • ${timeAgo(video.createdAt)}',
                    style: TextStyle(color: context.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: () {
                // Option to remove from history (You need to implement removeFromHistory in VideoService)
                // VideoService.removeFromHistory(video.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
