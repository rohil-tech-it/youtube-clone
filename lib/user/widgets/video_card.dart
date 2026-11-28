// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../screens/video_player_screen.dart';
import '../services/video_service.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import 'download_action.dart';
// import 'share_sheet.dart'; // <-- REMOVE THIS (Ippo thevai illa)
import 'video_actions.dart'; // <-- ITHU DHAAN MUKKIYAM
import '../services/queue_service.dart';

class VideoCard extends StatelessWidget {
  final Video video;
  final bool compact;
  const VideoCard({super.key, required this.video, this.compact = false});

  void _open(BuildContext context) {
    final nav = Navigator.of(context, rootNavigator: true);
    final route = MaterialPageRoute(
      builder: (_) => VideoPlayerScreen(video: video),
    );
    compact ? nav.pushReplacement(route) : nav.push(route);
  }

  Widget _thumb(double radius) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ThumbImage(url: video.thumbUrl),
        ),
        if (video.duration.isNotEmpty)
          Positioned(
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                video.duration,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (video.visibility != 'Public')
          Positioned(
            left: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                video.visibility,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  void _say(ScaffoldMessengerState m, String text, {VoidCallback? undo}) {
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        action: undo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: undo),
      ),
    );
  }

  // YouTube-style Bottom Sheet Menu
  void _showVideoMenu(BuildContext context) {
    final owner = FirebaseAuth.instance.currentUser?.uid == video.channelId;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                _menuItem(
                  sheetContext,
                  Icons.playlist_play_rounded,
                  'Play next in queue',
                  () {
                    QueueService.instance.playNext(video);
                    _say(messenger, 'Will play next after this video');
                  },
                ),
                _menuItem(
                  sheetContext,
                  Icons.watch_later_outlined,
                  'Save to Watch later',
                  () async {
                    await VideoService.toggleMark('saved', video.id, true);
                    if (context.mounted)
                      snack(context, 'Saved to Watch later.');
                  },
                ),
                _menuItem(
                  sheetContext,
                  Icons.playlist_add_rounded,
                  'Save to playlist',
                  () {
                    VideoActions.showSaveToPlaylist(
                      context,
                      video,
                    ); // <-- FIXED
                  },
                ),
                // Real download (mobile: saved in app, web: opens file)
                _menuItem(sheetContext, Icons.download_rounded, 'Download', () {
                  downloadVideo(context, video);
                }),

                // 🔥 FIXED: Ippo VideoActions.showShareMenu use pandrom
                _menuItem(sheetContext, Icons.share_outlined, 'Share', () {
                  VideoActions.showShareMenu(context, video);
                }),

                const Divider(),

                _menuItem(sheetContext, Icons.block, 'Not interested', () {
                  VideoService.hideVideo(video.id).catchError(
                    (_) => _say(messenger, 'Could not save. Please try again.'),
                  );
                  _say(
                    messenger,
                    'Video hidden. You will see fewer like this.',
                    undo: () => VideoService.unhideVideo(video.id),
                  );
                }),
                _menuItem(
                  sheetContext,
                  Icons.do_not_disturb_on_outlined,
                  "Don't recommend channel",
                  () {
                    VideoService.blockChannel(video.channelId).catchError(
                      (_) =>
                          _say(messenger, 'Could not save. Please try again.'),
                    );
                    _say(
                      messenger,
                      "Won't recommend ${video.channelName}",
                      undo: () => VideoService.unblockChannel(video.channelId),
                    );
                  },
                ),
                _menuItem(sheetContext, Icons.flag_outlined, 'Report', () {
                  VideoActions.showReportDialog(context, video); // <-- FIXED
                }),
                if (owner) ...[
                  const Divider(),
                  _menuItem(
                    sheetContext,
                    Icons.delete_outline_rounded,
                    'Delete',
                    () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete video?'),
                          content: const Text(
                            'This video will be permanently deleted.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text(
                                'Delete',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await VideoService.deleteVideo(video);
                        if (context.mounted) snack(context, 'Video deleted');
                      }
                    },
                    isDanger: true,
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  // Helper widget for the menu rows
  Widget _menuItem(
    BuildContext sheetContext,
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDanger = false,
  }) {
    final color = isDanger
        ? Theme.of(sheetContext).colorScheme.error
        : Theme.of(sheetContext).colorScheme.onSurface;

    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 15,
          color: color,
        ),
      ),
      onTap: () {
        // For async actions like Delete, we let the dialog handle the sheet closing later.
        // For others, we close the sheet immediately.
        if (title != 'Delete') {
          Navigator.pop(sheetContext);
        }
        onTap();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = '${fmtCount(video.views)} views • ${timeAgo(video.createdAt)}';

    if (compact) {
      return InkWell(
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 150, child: _thumb(14)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      video.channelName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.muted),
                    ),
                    Text(
                      meta,
                      style: TextStyle(fontSize: 11.5, color: context.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: context.isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.all(8), child: _thumb(18)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 2, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AvatarRing(url: video.channelAvatar, size: 38, ring: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.5,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                video.channelName,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.verified,
                              size: 13,
                              color: AppColors.accent,
                            ),
                            Text(
                              '  •  $meta',
                              style: TextStyle(
                                fontSize: 12,
                                color: context.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.more_vert, size: 20, color: context.muted),
                    onPressed: () => _showVideoMenu(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
