// ignore_for_file: unnecessary_underscores

import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../data/video_model.dart';
import '../services/subscription_service.dart';
import '../services/video_service.dart';
import '../widgets/video_card.dart';
import 'channel_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});
  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  late final Stream<List<ChannelSub>> _subs =
      SubscriptionService.mySubscriptions();
  late final Stream<List<Video>> _feed = VideoService.feed();

  void _openChannel(ChannelSub s) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ChannelScreen(channelId: s.id, name: s.name, avatar: s.avatar),
      ),
    );
  }

  Widget _channelRow(List<ChannelSub> subs) => SizedBox(
    height: 100,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: subs.length,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (_, i) {
        final s = subs[i];
        return GestureDetector(
          onTap: () => _openChannel(s),
          child: Column(
            children: [
              AvatarRing(url: s.avatar, size: 58, ring: true),
              const SizedBox(height: 6),
              SizedBox(
                width: 68,
                child: Text(
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _latestVideos(List<ChannelSub> subs) => StreamBuilder<List<Video>>(
    stream: _feed,
    builder: (context, snap) {
      if (snap.hasError) {
        return Padding(
          padding: const EdgeInsets.all(30),
          child: Center(
            child: Text(
              'Could not load videos',
              style: TextStyle(color: context.muted),
            ),
          ),
        );
      }
      if (!snap.hasData) return const LoadingView();
      
      final ids = subs.map((s) => s.id).toSet();
      final list = snap.data!.where((v) => ids.contains(v.channelId)).toList();
      
      if (list.isEmpty) {
        return const Padding(
          padding: EdgeInsets.only(top: 20),
          child: EmptyState(
            icon: Icons.video_library_outlined,
            title: 'No new videos',
            subtitle: 'Your channels have not uploaded anything yet',
          ),
        );
      }

      // Responsive Grid
      return LayoutBuilder(
        builder: (context, constraints) {
          int crossAxisCount = 1;
          if (constraints.maxWidth > 900) {
            crossAxisCount = 3;
          } else if (constraints.maxWidth > 600) {
            crossAxisCount = 2;
          }

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: constraints.maxWidth > 600 ? 1.1 : 1.25,
            ),
            itemCount: list.length,
            itemBuilder: (_, i) => VideoCard(video: list[i]),
          );
        },
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    // True when opened from Profile (pushed route) -> show back arrow.
    final pushed = Navigator.of(context).canPop();

    final body = StreamBuilder<List<ChannelSub>>(
      stream: _subs,
      builder: (context, snap) {
        final subs = snap.data ?? const <ChannelSub>[];
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200), // Web width limit
            child: ListView(
              padding: const EdgeInsets.only(bottom: 110),
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(18, pushed ? 6 : 16, 18, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!pushed) ...[
                        const Text(
                          'Subscriptions',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.6,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (subs.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${subs.length} channel${subs.length == 1 ? '' : 's'}',
                            style: TextStyle(color: context.muted, fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
                if (snap.hasError)
                  Padding(
                    padding: const EdgeInsets.all(30),
                    child: Center(
                      child: Text(
                        'Could not load subscriptions',
                        style: TextStyle(color: context.muted),
                      ),
                    ),
                  )
                else if (!snap.hasData)
                  const LoadingView()
                else if (subs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyState(
                      icon: Icons.subscriptions_outlined,
                      title: 'No subscriptions yet',
                      subtitle:
                          'Subscribe to channels and their videos will show up here',
                    ),
                  )
                else ...[
                  _channelRow(subs),
                  const SizedBox(height: 10),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(18, 8, 18, 12),
                    child: Text(
                      'Latest from your channels',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ),
                  _latestVideos(subs),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (pushed) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'Subscriptions',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        body: body,
      );
    }

    return SafeArea(bottom: false, child: body);
  }
}