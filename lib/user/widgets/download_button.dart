import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/video_model.dart';
import '../screens/downloads_screen.dart';
import '../services/download_service.dart';
import 'download_action.dart';

class DownloadButton extends StatefulWidget {
  final Video video;
  const DownloadButton({super.key, required this.video});
  @override
  State<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  final _d = DownloadService.instance;

  @override
  void initState() {
    super.initState();
    _d.load();
  }

  void _tap() {
    // Already downloaded on mobile: open the Downloads page
    if (!kIsWeb && _d.isDownloaded(widget.video.id)) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DownloadsScreen()),
      );
      return;
    }
    downloadVideo(context, widget.video);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _d,
      builder: (context, _) {
        final done = !kIsWeb && _d.isDownloaded(widget.video.id);
        final p = _d.progress[widget.video.id];
        final Widget icon = p != null
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  value: p == 0 ? null : p,
                  color: AppColors.accent,
                ),
              )
            : Icon(
                done ? Icons.download_done_rounded : Icons.download_rounded,
                size: 19,
                color: done ? AppColors.accent : null,
              );
        final label = p != null
            ? '${(p * 100).toInt()}%'
            : (done ? 'Downloaded' : 'Download');
        return Material(
          color: context.card,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: _tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}