// ignore_for_file: unnecessary_underscores

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/responsive.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../../data/constants.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../widgets/video_card.dart';
import '../widgets/yt_video_card.dart';
import 'search_screen.dart';
import 'shorts_screen.dart';
import 'upload_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selected = 0;
  late final Stream<List<Video>> _feed = VideoService.feed();
  late final Stream<List<Video>> _shorts = VideoService.shorts();

  void _openUpload() {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute(builder: (_) => const UploadScreen()));
  }

  Widget _mobileHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: AppColors.gradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'MiniTube',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            letterSpacing: -.8,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SearchScreen()),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.card,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.search_rounded, size: 21),
          ),
        ),
      ],
    ),
  );

  Widget _chips(bool wide) {
    final off = context.muted.withValues(alpha: 0.12);
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 16, vertical: 8),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = selected == i;
          return MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => setState(() => selected = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: on ? AppColors.gradient : null,
                  color: on ? null : off,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  categories[i],
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: on ? Colors.white : null,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _content(bool wide, List<Video> all) {
    final videos = selected == 0
        ? all
        : all.where((v) => v.category == categories[selected]).toList();

    if (videos.isEmpty) {
      return EmptyState(
        icon: Icons.video_library_outlined,
        title: 'No videos found',
        subtitle: 'Be the first to upload a video.',
        action: ElevatedButton(
          onPressed: _openUpload,
          child: const Text('Upload video'),
        ),
      );
    }

    if (!wide) {
      return ListView.builder(
        padding: const EdgeInsets.only(top: 6, bottom: 24),
        itemCount: videos.length,
        itemBuilder: (_, i) => VideoCard(video: videos[i]),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        const pad = 24.0, gap = 16.0;
        final avail = c.maxWidth - pad * 2;
        final cols = math.max(1, math.min(6, (avail / 320).floor()));
        final cellW = (avail - gap * (cols - 1)) / cols;
        final extent = cellW * 9 / 16 + 108; // thumbnail + text block
        final firstCount = math.min(videos.length, cols * 2);

        SliverGrid grid(List<Video> list) => SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (_, i) => YtVideoCard(video: list[i]),
            childCount: list.length,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: gap,
            mainAxisSpacing: 24,
            mainAxisExtent: extent,
          ),
        );

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(pad, 8, pad, 24),
              sliver: grid(videos.sublist(0, firstCount)),
            ),
            SliverToBoxAdapter(
              child: _ShortsShelf(stream: _shorts, pad: pad),
            ),
            if (videos.length > firstCount)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(pad, 8, pad, 40),
                sliver: grid(videos.sublist(firstCount)),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = Responsive.isWide(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (!wide) _mobileHeader(),
            _chips(wide),
            Expanded(
              child: StreamBuilder<List<Video>>(
                stream: _feed,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Error: ${snap.error}', // <-- Exact error kaatum
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    );
                  }
                  if (!snap.hasData) return const LoadingView();
                  return _content(wide, snap.data!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Shorts shelf (web) ----------------
class _ShortsShelf extends StatelessWidget {
  final Stream<List<Video>> stream;
  final double pad;
  const _ShortsShelf({required this.stream, required this.pad});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Video>>(
      stream: stream,
      builder: (context, snap) {
        final list = (snap.data ?? []).take(12).toList();
        if (list.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 12),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, color: AppColors.accent, size: 26),
                  const SizedBox(width: 6),
                  const Text(
                    'Shorts',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 356,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: pad),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _shortCard(list[i]),
              ),
            ),
            const SizedBox(height: 28),
          ],
        );
      },
    );
  }

  Widget _shortCard(Video v) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        // Opens the Shorts section AT this short (like YouTube)
        onTap: () {
          ShortsScreen.openId.value = v.id;
          ShellNav.tab.value = 1;
        },
        child: SizedBox(
          width: 200,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ThumbImage(url: v.thumbUrl),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                      stops: [0.55, 1],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${fmtCount(v.views)} views',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}