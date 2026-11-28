import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../widgets/channel_profile.dart';
import '../widgets/create_channel_dialog.dart';
import 'channel_screen.dart';
import 'help_screen.dart';
import 'settings_screen.dart';
import 'upload_screen.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  static const _tabs = <String, IconData>{
    'Dashboard': Icons.dashboard_outlined,
    'Content': Icons.video_library_outlined,
    'Insights': Icons.insert_chart_outlined_rounded,
    'Community': Icons.people_alt_outlined,
    'Subtitles': Icons.subtitles_outlined,
    'Content detection': Icons.manage_search_rounded,
    'Earn': Icons.monetization_on_outlined,
    'Customization': Icons.auto_fix_high_outlined,
    'Audio library': Icons.library_music_outlined,
  };

  final _uid = AuthService.user!.uid;
  final _name = TextEditingController();
  StreamSubscription<List<Video>>? _videoSub;
  StreamSubscription<int>? _subscriberSub;
  List<Video>? _list;
  bool _listFailed = false;
  int _subscribers = 0;

  int _tab = 0;
  String _handle = '';
  Uint8List? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.text = AuthService.name;
    _load();
    _videoSub = VideoService.channel(_uid, includePrivate: true).listen(
      (l) => setState(() => _list = l),
      onError: (Object e) {
        debugPrint('Studio videos error: $e');
        setState(() => _listFailed = true);
      },
    );
    _subscriberSub = VideoService.subscribers(_uid).listen(
      (n) => setState(() => _subscribers = n),
      onError: (Object e) => debugPrint('Studio subscribers error: $e'),
    );
  }

  @override
  void dispose() {
    _videoSub?.cancel();
    _subscriberSub?.cancel();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final c = await ChannelInfo.load(_uid);
      if (c == null || !mounted) return;
      setState(() {
        _name.text = c.name;
        _handle = c.handle;
      });
    } catch (e) {
      debugPrint('Studio load error: $e');
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _pickPhoto() async {
    try {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
    } catch (_) {
      _snack('Could not open the picture');
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _snack('Enter a name');
      return;
    }
    setState(() => _saving = true);
    try {
      await ChannelProfile.update(name: name, photo: _photo);
      if (mounted) setState(() => _photo = null);
      _snack('Channel updated');
    } catch (e) {
      debugPrint('Studio save error: $e');
      _snack('Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _avatar(double size) => _photo != null
      ? CircleAvatar(radius: size / 2, backgroundImage: MemoryImage(_photo!))
      : AvatarRing(url: AuthService.avatar, size: size);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 800;
    final body = switch (_tab) {
      0 => _dashboard(),
      1 => _content(),
      2 => _insights(),
      3 => _community(),
      4 => _subtitles(),
      5 => _notReady('Content detection',
          'Copyright detection is not available in MiniTube yet.'),
      6 => _earn(),
      7 => _customization(),
      _ => _notReady('Audio library', 'No audio tracks have been added yet.'),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('MiniTube Studio'),
        actions: [
          TextButton.icon(
            onPressed: () => _open(const UploadScreen()),
            icon: const Icon(Icons.video_call_outlined),
            label: const Text('Create'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(child: SafeArea(child: Builder(builder: _drawerList))),
      body: wide
          ? Row(children: [
              SizedBox(width: 240, child: _sidebar()),
              const VerticalDivider(width: 1),
              Expanded(child: body),
            ])
          : body,
    );
  }

  Widget _drawerList(BuildContext drawerContext) =>
      _sidebar(onPick: () => Scaffold.of(drawerContext).closeDrawer());

  Widget _sidebar({VoidCallback? onPick}) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      children: [
        Center(child: _avatar(110)),
        const SizedBox(height: 12),
        const Text('Your channel',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700)),
        Text(_name.text,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 12.5)),
        const SizedBox(height: 20),
        for (var i = 0; i < _tabs.length; i++)
          ListTile(
            selected: i == _tab,
            selectedColor: AppColors.accent,
            leading: Icon(_tabs.values.elementAt(i)),
            title: Text(_tabs.keys.elementAt(i)),
            onTap: () {
              setState(() => _tab = i);
              onPick?.call();
            },
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Settings'),
          onTap: () => _open(const SettingsScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.feedback_outlined),
          title: const Text('Send feedback'),
          onTap: _feedback,
        ),
      ],
    );
  }

  Future<void> _feedback() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => const FeedbackDialog(),
    );
    if (sent == true) _snack('Thanks for your feedback');
  }

  Widget _withVideos(Widget Function(List<Video> list) build) {
    if (_listFailed) {
      return const Center(child: Text('Could not load your videos'));
    }
    final list = _list;
    if (list == null) return const Center(child: CircularProgressIndicator());
    return build(list);
  }

  Widget _notReady(String title, String message) => _page(title, [
        Text(message, style: TextStyle(color: context.muted)),
      ]);

  Widget _subtitles() => _withVideos((list) => _page('Channel subtitles', [
        Text('Adding subtitles is not available yet.',
            style: TextStyle(color: context.muted)),
        const SizedBox(height: 12),
        for (final v in list)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: const Text('No subtitles'),
          ),
      ]));

  Widget _goal(String label, int value, int target) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label: $value / $target'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (value / target).clamp(0.0, 1.0),
              minHeight: 8,
              color: AppColors.accent,
              backgroundColor: Theme.of(context).dividerColor,
            ),
          ],
        ),
      );

  Widget _earn() => _withVideos((list) => _page('Channel earnings', [
        Text('MiniTube has no payments. These are sample growth goals.',
            style: TextStyle(color: context.muted)),
        const SizedBox(height: 18),
        _goal('Subscribers', _subscribers, 100),
        _goal('Views', list.fold<int>(0, (a, v) => a + v.views), 1000),
      ]));

  // ---------- Insights ----------
  Widget _insights() {
    return _withVideos((list) {
        final top = [...list]..sort((a, b) => b.views.compareTo(a.views));
        final views = top.fold<int>(0, (a, v) => a + v.views);
        final likes = top.fold<int>(0, (a, v) => a + v.likes);
        final max = top.isEmpty || top.first.views == 0 ? 1 : top.first.views;

        return _page('Insights', [
          Wrap(spacing: 12, runSpacing: 12, children: [
            _stat('Total views', views),
            _stat('Total likes', likes),
            _stat('Shorts', top.where((v) => v.isShort).length),
            _stat('Avg views', top.isEmpty ? 0 : (views / top.length).round()),
          ]),
          const SizedBox(height: 24),
          const Text('Top videos',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (top.isEmpty) const Text('No videos yet'),
          for (final v in top.take(10))
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(v.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 12),
                    Text('${v.views} views',
                        style: TextStyle(color: context.muted)),
                  ]),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: v.views / max,
                    minHeight: 8,
                    color: AppColors.accent,
                    backgroundColor: Theme.of(context).dividerColor,
                  ),
                ],
              ),
            ),
        ]);
    });
  }

  // ---------- Community (comments) ----------
  Widget _community() {
    return _withVideos((list) {
        return _page('Community', [
          if (list.isEmpty) const Text('No videos yet'),
          for (final v in list)
            ExpansionTile(
              key: PageStorageKey(v.id),
              title:
                  Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: const Text('Tap to see comments'),
              children: [_comments(v.id)],
            ),
        ]);
    });
  }

  Widget _comments(String videoId) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: VideoService.comments(videoId),
      builder: (context, snap) {
        if (snap.hasError) {
          return const ListTile(title: Text('Could not load comments'));
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        if (snap.data!.isEmpty) {
          return const ListTile(title: Text('No comments yet'));
        }
        return Column(children: [
          for (final c in snap.data!)
            ListTile(
              title: Text('${c['name'] ?? 'User'}',
                  style: TextStyle(color: context.muted, fontSize: 12.5)),
              subtitle: Text('${c['text'] ?? ''}'),
              trailing: IconButton(
                tooltip: 'Delete comment',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () =>
                    _deleteComment(videoId, c['id'] as String),
              ),
            ),
        ]);
      },
    );
  }

  Future<void> _deleteComment(String videoId, String commentId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete comment?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await VideoService.deleteComment(videoId, commentId);
      _snack('Comment deleted');
    } catch (e) {
      debugPrint('Delete comment error: $e');
      _snack('Could not delete the comment');
    }
  }

  Widget _page(String title, List<Widget> children) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(
          key: ValueKey(title),
          padding: const EdgeInsets.all(20),
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, int value) => Container(
        width: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: context.muted)),
            const SizedBox(height: 6),
            Text('$value',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ],
        ),
      );

  Widget _dashboard() => _withVideos((list) => _page('Channel dashboard', [
        Wrap(spacing: 12, runSpacing: 12, children: [
          _stat('Subscribers', _subscribers),
          _stat('Videos', list.length),
          _stat('Views', list.fold<int>(0, (a, v) => a + v.views)),
          _stat('Likes', list.fold<int>(0, (a, v) => a + v.likes)),
        ]),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _open(ChannelScreen(
                channelId: _uid,
                name: _name.text,
                avatar: AuthService.avatar)),
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('View channel'),
          ),
        ),
      ]));

  Future<void> _delete(Video v) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete video?'),
        content: Text(v.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await VideoService.deleteVideo(v);
      _snack('Video deleted');
    } catch (e) {
      debugPrint('Delete error: $e');
      _snack('Could not delete the video');
    }
  }

  Widget _content() {
    return _withVideos((list) {
        return _page('Channel content', [
          if (list.isEmpty) const Text('No videos yet'),
          for (final v in list)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: SizedBox(
                width: 90,
                height: 52,
                child: Image.network(v.thumbUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.movie_outlined)),
              ),
              title: Text(v.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                  '${v.visibility} • ${v.views} views • ${v.likes} likes'),
              trailing: IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _delete(v),
              ),
            ),
        ]);
    });
  }

  Widget _customization() {
    return _page('Channel customization', [
      const Text('Picture', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Row(children: [
        _avatar(96),
        const SizedBox(width: 16),
        OutlinedButton(
          onPressed: _saving ? null : _pickPhoto,
          child: const Text('Change picture'),
        ),
      ]),
      const SizedBox(height: 24),
      TextField(
        controller: _name,
        maxLength: 40,
        decoration: const InputDecoration(labelText: 'Channel name'),
      ),
      const SizedBox(height: 8),
      Text(_handle.isEmpty ? '' : 'Handle: @$_handle',
          style: TextStyle(color: context.muted)),
      const SizedBox(height: 20),
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Publish'),
        ),
      ),
    ]);
  }
}