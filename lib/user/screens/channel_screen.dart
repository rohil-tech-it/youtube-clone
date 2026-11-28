import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../widgets/subscribe_button.dart';
import '../widgets/video_card.dart';
import 'upload_screen.dart';

/// YouTube-style channel page: banner, left-aligned header, Videos / Shorts tabs
/// and a responsive video grid (1-4 columns). Works on web + mobile.
class ChannelScreen extends StatefulWidget {
  final String channelId, name, avatar;
  const ChannelScreen({
    super.key,
    required this.channelId,
    required this.name,
    required this.avatar,
  });
  @override
  State<ChannelScreen> createState() => _ChannelScreenState();
}

class _ChannelScreenState extends State<ChannelScreen> {
  late final bool _mine =
      FirebaseAuth.instance.currentUser?.uid == widget.channelId;
  late final Stream<List<Video>> _videos = VideoService.channel(
    widget.channelId,
    includePrivate: _mine,
  );
  late final Stream<int> _subs = VideoService.subscribers(widget.channelId);

  int _tab = 0; // 0 = Videos, 1 = Shorts

  void _upload() => Navigator.of(
    context,
    rootNavigator: true,
  ).push(MaterialPageRoute(builder: (_) => const UploadScreen()));

  // ---------------- pieces ----------------
  Widget _banner(bool wide) => ClipRRect(
    borderRadius: BorderRadius.circular(wide ? 18 : 14),
    child: Container(
      height: wide ? 180 : 110,
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.gradient),
      child: Stack(
        children: [
          Positioned(
            right: 28,
            bottom: -26,
            child: Icon(
              Icons.play_circle_fill_rounded,
              size: wide ? 200 : 130,
              color: Colors.white.withValues(alpha: .14),
            ),
          ),
          Positioned(
            left: -30,
            top: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .08),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _action() {
    if (_mine) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        onPressed: _upload,
        icon: const Icon(Icons.cloud_upload_rounded, size: 20),
        label: const Text('Upload video'),
      );
    }
    return SubscribeButton(
      channelId: widget.channelId,
      name: widget.name,
      avatar: widget.avatar,
    );
  }

  Widget _header(bool wide, int videoCount, int views) {
    final handle = '@${widget.name.replaceAll(' ', '').toLowerCase()}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AvatarRing(url: widget.avatar, size: wide ? 128 : 80),
        SizedBox(width: wide ? 28 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: wide ? 32 : 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              StreamBuilder<int>(
                stream: _subs,
                builder: (_, s) {
                  final n = s.data ?? 0;
                  return Text(
                    '$handle  •  ${fmtCount(n)} ${n == 1 ? 'subscriber' : 'subscribers'}'
                    '  •  $videoCount ${videoCount == 1 ? 'video' : 'videos'}'
                    '  •  ${fmtCount(views)} views',
                    style: TextStyle(
                      fontSize: wide ? 14 : 12.5,
                      color: context.muted,
                      height: 1.45,
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _action(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tabBtn(String label, int count, int index) {
    final sel = _tab == index;
    return InkWell(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: sel ? AppColors.accent : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          '$label  $count',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
            color: sel ? null : context.muted,
          ),
        ),
      ),
    );
  }

  Widget _empty() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: EmptyState(
      icon: _tab == 0 ? Icons.video_library_outlined : Icons.bolt_rounded,
      title: _tab == 0
          ? (_mine
                ? 'You haven’t uploaded any videos yet'
                : 'This channel has no videos yet')
          : (_mine
                ? 'You haven’t uploaded any Shorts yet'
                : 'This channel has no Shorts yet'),
      subtitle: _mine ? 'Upload your first one to get started.' : '',
      action: _mine
          ? FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
              onPressed: _upload,
              icon: const Icon(Icons.cloud_upload_rounded),
              label: const Text('Upload video'),
            )
          : null,
    ),
  );

  // ---------------- build ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: StreamBuilder<List<Video>>(
        stream: _videos,
        builder: (context, snap) {
          final all = snap.data ?? const <Video>[];
          final videos = all.where((v) => !v.isShort).toList();
          final shorts = all.where((v) => v.isShort).toList();
          final shown = _tab == 0 ? videos : shorts;
          final views = all.fold<int>(0, (a, b) => a + b.views);

          return LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final wide = w >= 900;
              final pad = w >= 600 ? 24.0 : 16.0;
              final contentW = (w > 1280 ? 1280.0 : w) - pad * 2;
              final cols = contentW >= 1100
                  ? 4
                  : contentW >= 800
                  ? 3
                  : contentW >= 520
                  ? 2
                  : 1;
              final cardW = (contentW - (cols - 1) * 16) / cols;

              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(pad, 8, pad, 40),
                    children: [
                      _banner(wide),
                      SizedBox(height: wide ? 24 : 18),
                      _header(wide, videos.length, views),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          _tabBtn('Videos', videos.length, 0),
                          _tabBtn('Shorts', shorts.length, 1),
                        ],
                      ),
                      Divider(height: 1, color: Colors.grey.shade300),
                      const SizedBox(height: 20),
                      if (!snap.hasData)
                        const LoadingView()
                      else if (shown.isEmpty)
                        _empty()
                      else
                        Wrap(
                          spacing: 16,
                          runSpacing: 24,
                          children: [
                            for (final v in shown)
                              SizedBox(
                                width: cardW,
                                child: VideoCard(video: v),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
