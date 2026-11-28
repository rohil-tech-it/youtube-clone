import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../models/admin_stats.dart';
import '../models/app_user.dart';
import '../services/admin_service.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/studio_widgets.dart';

class AdminOverviewScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;
  const AdminOverviewScreen({super.key, this.onNavigate});
  @override
  State<AdminOverviewScreen> createState() => _AdminOverviewScreenState();
}

class _AdminOverviewScreenState extends State<AdminOverviewScreen> {
  late final Stream<List<Video>> _videos = AdminService.videos();
  late final Stream<List<AppUser>> _users = AdminService.users();
  late final Future<int> _comments = AdminService.commentCount();

  void _go(int i) => widget.onNavigate?.call(i);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Video>>(
      stream: _videos,
      builder: (context, vs) => StreamBuilder<List<AppUser>>(
        stream: _users,
        builder: (context, us) {
          if (vs.hasError || us.hasError) {
            return EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Failed to load',
              subtitle: '${vs.error ?? us.error}',
            );
          }
          if (!vs.hasData || !us.hasData) return const LoadingView();
          final s = AdminStats.from(vs.data!, us.data!);
          const wd = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

          final sorted = List<Video>.of(vs.data!)
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          final latest = sorted.isEmpty ? null : sorted.first;

          return LayoutBuilder(
            builder: (context, c) {
              final pad = c.maxWidth >= 640 ? 24.0 : 16.0;
              final w = c.maxWidth - pad * 2;
              final cols = w >= 1000 ? 3 : (w >= 640 ? 2 : 1);
              const gap = 16.0;
              final cw = (w - gap * (cols - 1)) / cols;
              Widget sized(Widget child) => SizedBox(width: cw, child: child);

              return ListView(
                padding: EdgeInsets.fromLTRB(pad, 20, pad, 40),
                children: [
                  const StudioHeading('Channel dashboard'),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    crossAxisAlignment: WrapCrossAlignment.start,
                    children: [
                      // Latest content
                      sized(
                        _Card(
                          title: 'Latest content',
                          action: 'GO TO CONTENT',
                          onAction: () => _go(1),
                          child: latest == null
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 24,
                                  ),
                                  child: Text(
                                    'No videos uploaded yet',
                                    style: TextStyle(color: context.muted),
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: AspectRatio(
                                        aspectRatio: 16 / 9,
                                        child: ThumbImage(url: latest.thumbUrl),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      latest.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${timeAgo(latest.createdAt)}  •  ${latest.channelName}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _Metric('Views', fmtCount(latest.views)),
                                    _Metric('Likes', fmtCount(latest.likes)),
                                  ],
                                ),
                        ),
                      ),
                      // Channel analytics
                      sized(
                        _Card(
                          title: 'Channel analytics',
                          action: 'GO TO CONTENT',
                          onAction: () => _go(1),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total views',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                fmtCount(s.views),
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              Text(
                                '${fmtCount(s.likes)} likes  •  all time',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.muted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Divider(height: 1, color: studioLine(context)),
                              const SizedBox(height: 10),
                              _Metric('Videos', fmtCount(s.videos)),
                              _Metric('Shorts', fmtCount(s.shorts)),
                              FutureBuilder<int>(
                                future: _comments,
                                builder: (_, f) => _Metric(
                                  'Comments',
                                  f.hasData ? fmtCount(f.data!) : '...',
                                ),
                              ),
                              _Metric('Unlisted / Private', fmtCount(s.hidden)),
                            ],
                          ),
                        ),
                      ),
                      // Users
                      sized(
                        _Card(
                          title: 'Audience',
                          action: 'GO TO USERS',
                          onAction: () => _go(2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total users',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                fmtCount(s.users),
                                style: const TextStyle(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              Text(
                                '+${s.newUsers} in last 7 days',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: s.newUsers > 0
                                      ? Colors.green
                                      : context.muted,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Divider(height: 1, color: studioLine(context)),
                              const SizedBox(height: 8),
                              Text(
                                'Recent signups',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: context.muted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (s.recentUsers.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    'No users found',
                                    style: TextStyle(color: context.muted),
                                  ),
                                )
                              else
                                for (final u in s.recentUsers.take(4))
                                  ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: AvatarRing(
                                      url: u.avatar,
                                      size: 34,
                                    ),
                                    title: Text(
                                      u.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    subtitle: Text(
                                      u.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                    trailing: Text(
                                      u.createdAt == null
                                          ? ''
                                          : timeAgo(u.createdAt!),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.muted,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                      // Uploads
                      sized(
                        _Card(
                          title: 'Uploads - last 7 days',
                          child: MiniBarChart(
                            values: s.uploads7d,
                            labels: [for (final d in s.days) wd[d.weekday - 1]],
                          ),
                        ),
                      ),
                      // Top content
                      sized(
                        _Card(
                          title: 'Top content',
                          action: 'SEE MORE',
                          onAction: () => _go(1),
                          child: s.top.isEmpty
                              ? Text(
                                  'No data available',
                                  style: TextStyle(color: context.muted),
                                )
                              : HBarList(
                                  items: [
                                    for (final v in s.top)
                                      BarItem(v.title, v.views),
                                  ],
                                ),
                        ),
                      ),
                      // Categories
                      sized(
                        _Card(
                          title: 'Videos by category',
                          child: s.categories.isEmpty
                              ? Text(
                                  'No data available',
                                  style: TextStyle(color: context.muted),
                                )
                              : HBarList(items: s.categories.take(6).toList()),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  final String? action;
  final VoidCallback? onAction;
  const _Card({
    required this.title,
    required this.child,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return StudioPanel(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          child,
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: const Color(0xFF3EA6FF),
                ),
                child: Text(
                  action!,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: .4,
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label, value;
  const _Metric(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13.5, color: context.muted)),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
