// ignore_for_file: unnecessary_underscores, deprecated_member_use, curly_braces_in_flow_control_structures, duplicate_import

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/constants.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../../core/widgets/states.dart';
import '../../core/widgets/thumb_image.dart';
import '../services/admin_service.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/studio_widgets.dart';
import '../widgets/video_preview_dialog.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AdminVideosScreen extends StatefulWidget {
  final ValueListenable<String>? externalQuery;
  const AdminVideosScreen({super.key, this.externalQuery});
  @override
  State<AdminVideosScreen> createState() => _AdminVideosScreenState();
}

class _AdminVideosScreenState extends State<AdminVideosScreen> {
  late final Stream<List<Video>> _videos = AdminService.videos();
  final _qc = TextEditingController();
  String q = '', filter = 'All';

  @override
  void initState() {
    super.initState();
    widget.externalQuery?.addListener(_ext);
  }

  void _ext() {
    final v = widget.externalQuery!.value;
    _qc.text = v;
    setState(() => q = v);
  }

  @override
  void dispose() {
    widget.externalQuery?.removeListener(_ext);
    _qc.dispose();
    super.dispose();
  }

  bool _match(Video v) {
    final k = q.trim().toLowerCase();
    if (k.isNotEmpty &&
        !(v.title.toLowerCase().contains(k) ||
            v.channelName.toLowerCase().contains(k)))
      return false;
    switch (filter) {
      case 'Videos':
        return !v.isShort;
      case 'Shorts':
        return v.isShort;
      case 'Public':
        return v.visibility == 'Public';
      case 'Unlisted':
        return v.visibility == 'Unlisted';
      case 'Private':
        return v.visibility == 'Private';
      default:
        return true;
    }
  }

  Future<void> _edit(Video v) async {
    final title = TextEditingController(text: v.title);
    final desc = TextEditingController(text: v.description);
    final cats = categories.skip(1).toList();
    if (!cats.contains(v.category)) cats.add(v.category);
    var cat = v.category, vis = v.visibility;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Video details'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Title'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: desc,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: cat,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      for (final c in cats)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (x) => setS(() => cat = x!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: vis,
                    decoration: const InputDecoration(labelText: 'Visibility'),
                    items: [
                      for (final c in const ['Public', 'Unlisted', 'Private'])
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (x) => setS(() => vis = x!),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Save',
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true && title.text.trim().isNotEmpty) {
      await AdminService.updateVideo(v.id, {
        'title': title.text.trim(),
        'description': desc.text.trim(),
        'category': cat,
        'visibility': vis,
      });
      if (mounted) snack(context, 'Video updated successfully');
    }
  }

  Future<void> _delete(Video v) async {
    if (!await confirmDialog(
      context,
      'Delete video?',
      '"${v.title}" will be permanently deleted.',
    ))
      return;
    await AdminService.deleteVideo(v);
    if (mounted) snack(context, 'Video deleted successfully');
  }

  void _toggleVisibility(Video v) => AdminService.updateVideo(v.id, {
    'visibility': v.visibility == 'Public' ? 'Private' : 'Public',
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final pad = c.maxWidth >= 640 ? 24.0 : 16.0;
        final wide = c.maxWidth >= 900;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 20, pad, 12),
              child: const StudioHeading('Channel content'),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: StudioTabs(
                options: const [
                  'All',
                  'Videos',
                  'Shorts',
                  'Public',
                  'Unlisted',
                  'Private',
                ],
                selected: filter,
                onSelected: (v) => setState(() => filter = v),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 14, pad, 14),
              child: SizedBox(
                width: 460,
                child: StudioSearchField(
                  hint: 'Search title or channel',
                  controller: _qc,
                  onChanged: (v) => setState(() => q = v),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Video>>(
                stream: _videos,
                builder: (context, snap) {
                  if (snap.hasError)
                    return EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Failed to load',
                      subtitle: '${snap.error}',
                    );
                  if (!snap.hasData) return const LoadingView();
                  final list = snap.data!.where(_match).toList();
                  if (list.isEmpty)
                    return const EmptyState(
                      icon: Icons.video_library_outlined,
                      title: 'No videos found',
                    );
                  return Padding(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                    child: StudioPanel(
                      child: Column(
                        children: [
                          if (wide)
                            Container(
                              color: context.muted.withValues(alpha: .06),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: const Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: StudioHeadCell('Video'),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: StudioHeadCell('Visibility'),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: StudioHeadCell('Category'),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: StudioHeadCell('Date'),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: StudioHeadCell(
                                      'Views',
                                      align: TextAlign.right,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    child: StudioHeadCell(
                                      'Likes',
                                      align: TextAlign.right,
                                    ),
                                  ),
                                  SizedBox(width: 48),
                                ],
                              ),
                            ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: list.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: studioLine(context),
                              ),
                              itemBuilder: (_, i) => _VideoRow(
                                v: list[i],
                                wide: wide,
                                onPlay: () =>
                                    showVideoPreview(context, list[i]),
                                onEdit: () => _edit(list[i]),
                                onDelete: () => _delete(list[i]),
                                onToggle: () => _toggleVisibility(list[i]),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VideoRow extends StatefulWidget {
  final Video v;
  final bool wide;
  final VoidCallback onPlay, onEdit, onDelete, onToggle;
  const _VideoRow({
    required this.v,
    required this.wide,
    required this.onPlay,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });
  @override
  State<_VideoRow> createState() => _VideoRowState();
}

class _VideoRowState extends State<_VideoRow> {
  bool hover = false;

  Widget _menu() {
    final v = widget.v;
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: context.muted),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onSelected: (s) {
        if (s == 'edit') widget.onEdit();
        if (s == 'play') widget.onPlay();
        if (s == 'delete') widget.onDelete();
        if (s == 'hide') widget.onToggle();
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'play', child: Text('Play')),
        const PopupMenuItem(value: 'edit', child: Text('Edit details')),
        PopupMenuItem(
          value: 'hide',
          child: Text(
            v.visibility == 'Public' ? 'Make Private' : 'Make Public',
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Text('Delete forever', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  Widget _thumb(double w) => GestureDetector(
    onTap: widget.onPlay,
    child: SizedBox(
      width: w,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ThumbImage(url: widget.v.thumbUrl),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final v = widget.v;

    if (!widget.wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _thumb(116),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      AdminBadge(
                        v.visibility,
                        color: v.visibility == 'Public'
                            ? Colors.green
                            : Colors.orange,
                      ),
                      if (v.isShort)
                        const AdminBadge('Short', color: AppColors.accent2),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${fmtCount(v.views)} views  •  ${fmtCount(v.likes)} likes  •  ${timeAgo(v.createdAt)}',
                    style: TextStyle(fontSize: 11.5, color: context.muted),
                  ),
                ],
              ),
            ),
            _menu(),
          ],
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: Container(
        color: hover ? context.muted.withValues(alpha: .05) : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 6,
              child: Row(
                children: [
                  _thumb(132),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                v.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                            if (v.isShort) ...[
                              const SizedBox(width: 8),
                              const AdminBadge(
                                'Short',
                                color: AppColors.accent2,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 32,
                          child: hover
                              ? Row(
                                  children: [
                                    IconButton(
                                      tooltip: 'Details',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 19,
                                      ),
                                      onPressed: widget.onEdit,
                                    ),
                                    IconButton(
                                      tooltip: 'Play',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                        size: 21,
                                      ),
                                      onPressed: widget.onPlay,
                                    ),
                                    IconButton(
                                      tooltip: 'Delete',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      onPressed: widget.onDelete,
                                    ),
                                  ],
                                )
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    v.description.isEmpty
                                        ? v.channelName
                                        : v.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: context.muted,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: VisibilityCell(v.visibility),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                v.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                timeAgo(v.createdAt),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            SizedBox(
              width: 80,
              child: Text(
                fmtCount(v.views),
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            SizedBox(
              width: 80,
              child: Text(
                fmtCount(v.likes),
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            SizedBox(width: 48, child: _menu()),
          ],
        ),
      ),
    );
  }
}
