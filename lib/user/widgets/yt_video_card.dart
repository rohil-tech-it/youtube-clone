import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../screens/video_player_screen.dart';
import '../services/video_service.dart';

/// Flat, YouTube-web style video card for grids.
class YtVideoCard extends StatefulWidget {
  final Video video;
  const YtVideoCard({super.key, required this.video});

  @override
  State<YtVideoCard> createState() => _YtVideoCardState();
}

class _YtVideoCardState extends State<YtVideoCard> {
  bool _hover = false;

  void _open() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(video: widget.video)),
    );
  }

  Widget _badge(String text, {double size = 11}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: TextStyle(
                color: Colors.white,
                fontSize: size,
                fontWeight: FontWeight.w700)),
      );

  Widget _thumb() {
    final v = widget.video;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_hover ? 4 : 12),
        ),
        child: Stack(fit: StackFit.expand, children: [
          ThumbImage(url: v.thumbUrl),
          if (v.duration.isNotEmpty)
            Positioned(right: 8, bottom: 8, child: _badge(v.duration)),
          if (v.visibility != 'Public')
            Positioned(left: 8, top: 8, child: _badge(v.visibility, size: 10.5)),
        ]),
      ),
    );
  }

  Widget _menu() => PopupMenuButton<String>(
        tooltip: 'More',
        icon: Icon(Icons.more_vert, size: 20, color: context.muted),
        onSelected: (s) async {
          if (s == 'save') {
            await VideoService.toggleMark('saved', widget.video.id, true);
            if (mounted) snack(context, 'Saved to Watch later.');
          } else if (s == 'share') {
            await Clipboard.setData(ClipboardData(text: widget.video.videoUrl));
            if (mounted) snack(context, 'Link copied to clipboard.');
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'save', child: Text('Save to Watch later')),
          PopupMenuItem(value: 'share', child: Text('Copy link')),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _thumb(),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarRing(url: v.channelAvatar, size: 36, ring: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(v.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.3)),
                      const SizedBox(height: 4),
                      Text(v.channelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: context.muted)),
                      Text('${fmtCount(v.views)} views • ${timeAgo(v.createdAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: context.muted)),
                    ],
                  ),
                ),
                _menu(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}