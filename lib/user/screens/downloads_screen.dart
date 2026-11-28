// ignore_for_file: unnecessary_underscores

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../core/app_theme.dart';
import '../services/download_service.dart';

String fmtBytes(int b) {
  if (b >= 1073741824) return '${(b / 1073741824).toStringAsFixed(1)} GB';
  if (b >= 1048576) return '${(b / 1048576).toStringAsFixed(1)} MB';
  if (b >= 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
  return '$b B';
}

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  final _d = DownloadService.instance;

  @override
  void initState() {
    super.initState();
    _d.load();
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all downloads?'),
        content: const Text('This will free up space on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await _d.deleteAll();
  }

  Widget _empty(String title, String sub) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.download_rounded, color: Colors.white, size: 44),
          ),
          const SizedBox(height: 20),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(sub, textAlign: TextAlign.center, style: TextStyle(color: context.muted, height: 1.4)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          ListenableBuilder(
            listenable: _d,
            builder: (_, _) => _d.items.isEmpty
                ? const SizedBox()
                : IconButton(
                    tooltip: 'Delete all',
                    icon: const Icon(Icons.delete_sweep_rounded),
                    onPressed: _deleteAll,
                  ),
          ),
        ],
      ),
      body: kIsWeb
          ? _empty('Downloads are available on mobile',
              'Install the MiniTube app on your phone to watch videos offline.')
          : ListenableBuilder(
              listenable: _d,
              builder: (context, _) {
                if (_d.items.isEmpty && _d.progress.isEmpty) {
                  return _empty('Keep watching when your connection drops',
                      'Tap Download on any video to save it to this device.');
                }
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12, left: 4),
                          child: Text(
                            '${_d.items.length} video${_d.items.length == 1 ? '' : 's'}  •  ${fmtBytes(_d.totalBytes)} used',
                            style: TextStyle(color: context.muted, fontSize: 13),
                          ),
                        ),
                        for (final e in _d.progress.entries)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(18)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Downloading... ${(e.value * 100).toInt()}%',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: e.value == 0 ? null : e.value,
                                    minHeight: 6,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        for (final it in _d.items)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(18)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => _OfflinePlayer(item: it)),
                              ),
                              leading: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: AppColors.gradient,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
                              ),
                              title: Text(it.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(fmtBytes(it.bytes), style: TextStyle(color: context.muted, fontSize: 12)),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () => _d.delete(it.id),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _OfflinePlayer extends StatefulWidget {
  final DownloadItem item;
  const _OfflinePlayer({required this.item});
  @override
  State<_OfflinePlayer> createState() => _OfflinePlayerState();
}

class _OfflinePlayerState extends State<_OfflinePlayer> {
  late final VideoPlayerController _c = VideoPlayerController.file(File(widget.item.path));

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (mounted) {
        setState(() {});
        _c.play();
      }
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: Center(
        child: !_c.value.isInitialized
            ? const CircularProgressIndicator(color: AppColors.accent)
            : AspectRatio(
                aspectRatio: _c.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    VideoPlayer(_c),
                    ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable: _c,
                      builder: (_, v, __) => IconButton(
                        iconSize: 56,
                        color: Colors.white,
                        icon: Icon(v.isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded),
                        onPressed: () => v.isPlaying ? _c.pause() : _c.play(),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: VideoProgressIndicator(
                        _c,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: AppColors.accent,
                          bufferedColor: Colors.white30,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}