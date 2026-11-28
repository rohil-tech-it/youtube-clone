// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';

Future<void> showVideoPreview(BuildContext context, Video v) => showDialog(
  context: context,
  builder: (_) => _Preview(video: v),
);

class _Preview extends StatefulWidget {
  final Video video;
  const _Preview({required this.video});
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late final VideoPlayerController _c = VideoPlayerController.networkUrl(
    Uri.parse(widget.video.videoUrl),
  );

  @override
  void initState() {
    super.initState();
    _c
        .initialize()
        .then((_) {
          if (mounted) _c.play();
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                color: Colors.black,
                child: ValueListenableBuilder<VideoPlayerValue>(
                  valueListenable: _c,
                  builder: (context, value, _) {
                    if (value.hasError)
                      return const Center(
                        child: Text(
                          'Unable to play video',
                          style: TextStyle(color: Colors.white70),
                        ),
                      );
                    if (!value.isInitialized)
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      );
                    return GestureDetector(
                      onTap: () => value.isPlaying ? _c.pause() : _c.play(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(_c),
                          if (!value.isPlaying)
                            const Icon(
                              Icons.play_circle_fill_rounded,
                              color: Colors.white70,
                              size: 72,
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: VideoProgressIndicator(
                              _c,
                              allowScrubbing: true,
                              padding: const EdgeInsets.only(top: 8),
                              colors: const VideoProgressColors(
                                playedColor: AppColors.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${v.channelName}  •  ${fmtCount(v.views)} views  •  ${timeAgo(v.createdAt)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: context.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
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
