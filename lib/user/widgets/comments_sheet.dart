import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../services/video_service.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';

/// How the comments are shown.
/// sheet  = phone bottom sheet (unchanged mobile look)
/// panel  = web side panel (beside a Short, or a right-side drawer)
/// inline = web video page, under the video (no scroll of its own)
enum CommentsLayout { sheet, panel, inline }

/// From this width up, comments open as a side panel instead of a bottom sheet.
const double kCommentsWideBreak = 900;

class CommentsSheet extends StatefulWidget {
  final String videoId;
  final CommentsLayout layout;

  /// Panel only: shows a close (X) button when set.
  final VoidCallback? onClose;

  const CommentsSheet({
    super.key,
    required this.videoId,
    this.layout = CommentsLayout.sheet,
    this.onClose,
  });

  /// Phone: bottom sheet. Web / desktop: panel that slides in from the right.
  static void show(BuildContext c, String videoId) {
    if (MediaQuery.sizeOf(c).width >= kCommentsWideBreak) {
      showGeneralDialog<void>(
        context: c,
        barrierDismissible: true,
        barrierLabel: 'Close comments',
        barrierColor: Colors.black38,
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, _, __) => SafeArea(
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Material(
                color: ctx.card,
                elevation: 8,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  width: 420,
                  height: double.infinity,
                  child: CommentsSheet(
                    videoId: videoId,
                    layout: CommentsLayout.panel,
                    onClose: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ),
            ),
          ),
        ),
        transitionBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => CommentsSheet(videoId: videoId),
    );
  }

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _ctrl = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _stream = VideoService.comments(
    widget.videoId,
  );
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    setState(() => _sending = true);
    try {
      await VideoService.addComment(widget.videoId, t);
      _ctrl.clear();
    } catch (e) {
      if (mounted) snack(context, 'Failed to post comment: $e');
    }
    if (mounted) setState(() => _sending = false);
  }

  // ---------------------------------------------------------------
  // Pieces
  // ---------------------------------------------------------------
  Widget _tile(Map<String, dynamic> c, String? me, {EdgeInsets? padding}) {
    final at = (c['at'] as Timestamp?)?.toDate() ?? DateTime.now();
    return ListTile(
      contentPadding: padding,
      leading: AvatarRing(url: c['avatar'] ?? '', size: 38),
      title: Text(
        '${c['name'] ?? 'User'}  •  ${timeAgo(at)}',
        style: TextStyle(fontSize: 12, color: context.muted),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          c['text'] ?? '',
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
        ),
      ),
      trailing: c['uid'] == me
          ? IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () =>
                  VideoService.deleteComment(widget.videoId, c['id']),
            )
          : null,
    );
  }

  Widget _input() => Row(
    children: [
      Expanded(
        child: TextField(
          controller: _ctrl,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
          decoration: InputDecoration(
            hintText: 'Add a comment...',
            fillColor: context.isDark ? AppColors.bgDark : AppColors.bgLight,
          ),
        ),
      ),
      const SizedBox(width: 10),
      GestureDetector(
        onTap: _sending ? null : _send,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _sending
                ? const Padding(
                    padding: EdgeInsets.all(15),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded, color: Colors.white),
          ),
        ),
      ),
    ],
  );

  /// Scrollable list (sheet + panel).
  Widget _list(List<Map<String, dynamic>>? list, String? me) {
    if (list == null) return const LoadingView();
    if (list.isEmpty) {
      return const EmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No comments yet',
        subtitle: 'Be the first to comment!',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: list.length,
      itemBuilder: (_, i) => _tile(list[i], me),
    );
  }

  // ---------------------------------------------------------------
  // Phone bottom sheet (same as before)
  // ---------------------------------------------------------------
  Widget _sheet(List<Map<String, dynamic>>? list, String? me) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: SizedBox(
      height: MediaQuery.of(context).size.height * .7,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Comments',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          const Divider(),
          Expanded(child: _list(list, me)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _input(),
          ),
        ],
      ),
    ),
  );

  // ---------------------------------------------------------------
  // Web side panel (YouTube Shorts style)
  // ---------------------------------------------------------------
  Widget _panel(List<Map<String, dynamic>>? list, String? me) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
        child: Row(
          children: [
            const Text(
              'Comments',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            if (list != null) ...[
              const SizedBox(width: 8),
              Text(
                '${list.length}',
                style: TextStyle(fontSize: 16, color: context.muted),
              ),
            ],
            const Spacer(),
            if (widget.onClose != null)
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded),
                onPressed: widget.onClose,
              ),
          ],
        ),
      ),
      const Divider(height: 1),
      Expanded(child: _list(list, me)),
      const Divider(height: 1),
      Padding(padding: const EdgeInsets.all(12), child: _input()),
    ],
  );

  // ---------------------------------------------------------------
  // Web video page: under the video, page scrolls (YouTube watch page)
  // ---------------------------------------------------------------
  Widget _inline(List<Map<String, dynamic>>? list, String? me) => SizedBox(
    width: double.infinity,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            list == null ? 'Comments' : '${list.length} Comments',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 14),
          _input(),
          const SizedBox(height: 8),
          if (list == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No comments yet. Be the first to comment!',
                style: TextStyle(color: context.muted),
              ),
            )
          else
            for (final c in list)
              _tile(c, me, padding: const EdgeInsets.symmetric(vertical: 2)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        final list = snap.data;
        return switch (widget.layout) {
          CommentsLayout.sheet => _sheet(list, me),
          CommentsLayout.panel => _panel(list, me),
          CommentsLayout.inline => _inline(list, me),
        };
      },
    );
  }
}