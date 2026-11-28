// ignore_for_file: unnecessary_underscores

import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../models/admin_comment.dart';
import '../services/admin_service.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/studio_widgets.dart';

class AdminCommentsScreen extends StatefulWidget {
  const AdminCommentsScreen({super.key});
  @override
  State<AdminCommentsScreen> createState() => _AdminCommentsScreenState();
}

class _AdminCommentsScreenState extends State<AdminCommentsScreen> {
  late final Stream<List<AdminComment>> _comments = AdminService.comments();
  late final Stream<List<Video>> _videos = AdminService.videos();
  String q = '';

  Future<void> _delete(AdminComment c) async {
    if (!await confirmDialog(context, 'Delete comment?', '"${c.text}"')) return;
    await AdminService.deleteComment(c);
    if (mounted) snack(context, 'Comment deleted successfully');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final pad = box.maxWidth >= 640 ? 24.0 : 16.0;
      final wide = box.maxWidth >= 760;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: EdgeInsets.fromLTRB(pad, 20, pad, 12), child: const StudioHeading('Channel comments')),
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 4, pad, 14),
          child: SizedBox(width: 460, child: StudioSearchField(hint: 'Search comment or user', onChanged: (v) => setState(() => q = v))),
        ),
        Expanded(
          child: StreamBuilder<List<AdminComment>>(
            stream: _comments,
            builder: (context, cs) => StreamBuilder<List<Video>>(
              stream: _videos,
              builder: (context, vs) {
                if (cs.hasError) return EmptyState(icon: Icons.error_outline_rounded, title: 'Failed to load', subtitle: '${cs.error}');
                if (!cs.hasData) return const LoadingView();
                final byId = {for (final v in vs.data ?? <Video>[]) v.id: v};
                final k = q.trim().toLowerCase();
                final list = cs.data!.where((c) => k.isEmpty || c.text.toLowerCase().contains(k) || c.name.toLowerCase().contains(k)).toList();
                if (list.isEmpty) return const EmptyState(icon: Icons.forum_outlined, title: 'No comments found');

                return Padding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                  child: StudioPanel(
                    child: ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: studioLine(context)),
                      itemBuilder: (_, i) {
                        final c = list[i];
                        final video = byId[c.videoId];
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            AvatarRing(url: c.avatar, size: 40),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                                  const SizedBox(width: 8),
                                  Text(timeAgo(c.at), style: TextStyle(fontSize: 12, color: context.muted)),
                                ]),
                                const SizedBox(height: 4),
                                Text(c.text, style: const TextStyle(fontSize: 14, height: 1.4)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  IconButton(
                                    tooltip: 'Delete',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                                    onPressed: () => _delete(c),
                                  ),
                                  if (!wide) ...[
                                    const SizedBox(width: 6),
                                    Expanded(child: Text(video?.title ?? 'Deleted video', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.muted))),
                                  ],
                                ]),
                              ]),
                            ),
                            if (wide) ...[
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 230,
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  if (video != null)
                                    SizedBox(
                                      width: 84,
                                      child: ClipRRect(borderRadius: BorderRadius.circular(6), child: AspectRatio(aspectRatio: 16 / 9, child: ThumbImage(url: video.thumbUrl))),
                                    ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(video?.title ?? 'Deleted video', maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: context.muted))),
                                ]),
                              ),
                            ],
                          ]),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ]);
    });
  }
}