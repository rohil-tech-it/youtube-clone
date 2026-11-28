import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../screens/channel_screen.dart';
import '../services/video_service.dart';
import 'comments_sheet.dart';
import 'share_sheet.dart';
import 'subscribe_button.dart';
import 'download_button.dart';

class VideoDetails extends StatefulWidget {
  final Video video;
  final bool showUpNext;
  const VideoDetails({super.key, required this.video, this.showUpNext = true});
  @override
  State<VideoDetails> createState() => _VideoDetailsState();
}

class _VideoDetailsState extends State<VideoDetails> {
  late final Stream<Video?> _vs = VideoService.videoStream(widget.video.id);
  late final Stream<bool> _liked = VideoService.isLiked(widget.video.id);
  late final Stream<bool> _saved = VideoService.marked(
    'saved',
    widget.video.id,
  );
  late final Stream<List<Map<String, dynamic>>> _comments =
      VideoService.comments(widget.video.id);
  late final Stream<int> _subs = VideoService.subscribers(
    widget.video.channelId,
  );
  bool _expanded = false;

  Widget _pill(IconData i, String t, VoidCallback f, {bool active = false}) =>
      Padding(
        padding: const EdgeInsets.only(right: 10),
        child: GestureDetector(
          onTap: f,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              gradient: active ? AppColors.gradient : null,
              color: active ? null : context.card,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Icon(i, size: 18, color: active ? Colors.white : null),
                const SizedBox(width: 7),
                Text(
                  t,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: active ? Colors.white : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Video?>(
      stream: _vs,
      builder: (context, snap) {
        final v = snap.data ?? widget.video;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Text(
                v.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                '${fmtCount(v.views)} views  •  ${timeAgo(v.createdAt)}',
                style: TextStyle(fontSize: 12.5, color: context.muted),
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChannelScreen(
                    channelId: v.channelId,
                    name: v.channelName,
                    avatar: v.channelAvatar,
                  ),
                ),
              ),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    AvatarRing(url: v.channelAvatar, size: 42, ring: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  v.channelName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 14,
                                color: AppColors.accent,
                              ),
                            ],
                          ),
                          StreamBuilder<int>(
                            stream: _subs,
                            builder: (_, s) => Text(
                              '${fmtCount(s.data ?? 0)} subscribers',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SubscribeButton(
                      channelId: v.channelId,
                      name: v.channelName,
                      avatar: v.channelAvatar,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  StreamBuilder<bool>(
                    stream: _liked,
                    builder: (_, s) {
                      final on = s.data ?? false;
                      return _pill(
                        on ? Icons.favorite : Icons.favorite_border,
                        fmtCount(v.likes),
                        () => VideoService.toggleLike(v.id, on),
                        active: on,
                      );
                    },
                  ),
                  _pill(
                    Icons.share_outlined,
                    'Share',
                    () => ShareSheet.show(context, v, centered: true),
                  ),
                  StreamBuilder<bool>(
                    stream: _saved,
                    builder: (_, s) {
                      final on = s.data ?? false;
                      return _pill(
                        on ? Icons.bookmark : Icons.bookmark_border,
                        on ? 'Saved' : 'Save',
                        () => VideoService.toggleMark('saved', v.id, !on),
                        active: on,
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: DownloadButton(video: v),
                  ),
                ],
              ),
            ),
            if (v.description.isNotEmpty) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.card,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    v.description,
                    maxLines: _expanded ? null : 3,
                    overflow: _expanded ? null : TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5, height: 1.4),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: _comments,
              builder: (_, s) {
                final list = s.data ?? [];
                return GestureDetector(
                  onTap: () => CommentsSheet.show(context, v.id),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.card,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Comments',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${list.length}',
                              style: TextStyle(color: context.muted),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.unfold_more,
                              size: 18,
                              color: context.muted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            AvatarRing(
                              url: list.isNotEmpty
                                  ? (list.first['avatar'] ?? '')
                                  : '',
                              size: 30,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                list.isNotEmpty
                                    ? (list.first['text'] ?? '')
                                    : 'Add a comment...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (widget.showUpNext)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 22, 16, 6),
                child: Text(
                  'Up next',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
          ],
        );
      },
    );
  }
}
