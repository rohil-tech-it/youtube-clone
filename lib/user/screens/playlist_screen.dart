import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../../data/video_model.dart';
import '../services/queue_service.dart';
import '../services/video_service.dart';
import '../widgets/video_actions.dart';
import 'video_player_screen.dart';

// ======================================================
// Helper: Prompt Name Dialog
// ======================================================
Future<String?> promptName(
  BuildContext context, {
  required String title,
  String? initial,
  String action = 'Save',
}) async {
  final controller = TextEditingController(text: initial ?? '');
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Enter name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: Text(action),
        ),
      ],
    ),
  );
  return (result != null && result.isNotEmpty) ? result : null;
}

List<String> _idsOf(Map<String, dynamic> p) =>
    List<String>.from((p['videoIds'] as List?) ?? const []);

Future<void> _rename(BuildContext context, String id, String current) async {
  final name = await promptName(
    context,
    title: 'Rename playlist',
    initial: current,
  );
  if (name == null || name == current) return;
  try {
    await VideoService.renamePlaylist(id, name);
  } catch (_) {}
}

Future<bool> _delete(BuildContext context, String id, String name) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete playlist?'),
      content: Text('"$name" will be deleted. Your videos are not deleted.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await VideoService.deletePlaylist(id);
    return true;
  } catch (_) {
    return false;
  }
}

// ======================================================
// All playlists
// ======================================================
class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key});
  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  late final Stream<List<Map<String, dynamic>>> _lists =
      VideoService.playlists();

  Future<void> _create() async {
    final name = await promptName(
      context,
      title: 'New playlist',
      action: 'Create',
    );
    if (name == null) return;
    try {
      await VideoService.createPlaylist(name);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not create the playlist'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Playlists',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'New playlist',
            icon: const Icon(Icons.add_rounded),
            onPressed: _create,
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _lists,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'Could not load playlists',
                style: TextStyle(color: context.muted),
              ),
            );
          }
          if (!snap.hasData) return const LoadingView();
          final lists = snap.data!;
          if (lists.isEmpty) {
            return EmptyState(
              icon: Icons.playlist_play_rounded,
              title: 'No playlists yet',
              subtitle: 'Create a playlist and add videos to it.',
              action: ElevatedButton(
                onPressed: _create,
                child: const Text('New playlist'),
              ),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  for (final p in lists)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: context.card,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlaylistDetailScreen(
                              id: p['id'] as String,
                              name: (p['name'] as String?) ?? 'Playlist',
                            ),
                          ),
                        ),
                        leading: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: AppColors.gradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.playlist_play_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        title: Text(
                          (p['name'] as String?) ?? 'Playlist',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${_idsOf(p).length} video${_idsOf(p).length == 1 ? '' : 's'}',
                          style: TextStyle(color: context.muted, fontSize: 12),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            final id = p['id'] as String;
                            final name = (p['name'] as String?) ?? 'Playlist';
                            if (v == 'rename') _rename(context, id, name);
                            if (v == 'delete') _delete(context, id, name);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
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

// ======================================================
// One playlist
// ======================================================
class PlaylistDetailScreen extends StatefulWidget {
  final String id, name;
  const PlaylistDetailScreen({super.key, required this.id, required this.name});
  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  late final Stream<Map<String, dynamic>?> _pl = VideoService.playlist(
    widget.id,
  );
  late final Stream<List<Video>> _all = VideoService.all();

  void _open(Video v) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute(builder: (_) => VideoPlayerScreen(video: v)));
  }

  void _playAll(List<Video> vids) {
    if (vids.isEmpty) return;
    QueueService.instance.setQueue(vids.skip(1).toList());
    _open(vids.first);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _pl,
      builder: (context, ps) {
        final p = ps.data;
        final name = (p?['name'] as String?) ?? widget.name;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            actions: [
              IconButton(
                tooltip: 'Rename',
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => _rename(context, widget.id, name),
              ),
              IconButton(
                tooltip: 'Delete playlist',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  final ok = await _delete(context, widget.id, name);
                  if (ok && nav.mounted) nav.pop();
                },
              ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (ps.hasError) {
                return Center(
                  child: Text(
                    'Could not load this playlist',
                    style: TextStyle(color: context.muted),
                  ),
                );
              }
              if (!ps.hasData) return const LoadingView();
              if (p == null) {
                return const EmptyState(
                  icon: Icons.playlist_remove_rounded,
                  title: 'Playlist not found',
                  subtitle: 'It may have been deleted.',
                );
              }
              final ids = _idsOf(p);

              return StreamBuilder<List<Video>>(
                stream: _all,
                builder: (context, vs) {
                  if (!vs.hasData) return const LoadingView();
                  final map = {for (final v in vs.data!) v.id: v};
                  final vids = [
                    for (final id in ids)
                      if (map[id] != null) map[id]!,
                  ];

                  if (vids.isEmpty) {
                    return const EmptyState(
                      icon: Icons.video_library_outlined,
                      title: 'This playlist is empty',
                      subtitle:
                          'Use "Save to playlist" on any video to add it here.',
                    );
                  }

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${vids.length} video${vids.length == 1 ? '' : 's'}',
                                    style: TextStyle(
                                      color: context.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => _playAll(vids),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Play all'),
                                ),
                              ],
                            ),
                          ),
                          for (final v in vids)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: context.card,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.fromLTRB(
                                  10,
                                  8,
                                  4,
                                  8,
                                ),
                                onTap: () => _open(v),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: 110,
                                    height: 62,
                                    child: ThumbImage(url: v.thumbUrl),
                                  ),
                                ),
                                title: Text(
                                  v.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  v.channelName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: context.muted,
                                    fontSize: 12,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Remove from playlist',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () =>
                                      VideoService.removeFromPlaylist(
                                        widget.id,
                                        v.id,
                                      ),
                                ),
                              ),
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
      },
    );
  }
}
