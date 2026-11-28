import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_theme.dart';
import '../../core/widgets/thumb_image.dart';
import '../../data/video_model.dart';

class ShareSheet {
  /// Web / tablet (width >= 600): centred dialog, like YouTube.
  /// Phone: bottom sheet.
  /// Pass centered: false to force the bottom sheet everywhere.
  static Future<void> show(
    BuildContext context,
    Video v, {
    bool centered = true,
  }) {
    final wide = MediaQuery.of(context).size.width >= 600;

    if (centered && wide) {
      return showDialog<void>(
        context: context,
        barrierColor: Colors.black54,
        builder: (ctx) => Dialog(
          backgroundColor: ctx.card,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _ShareBody(video: v, dialog: true),
          ),
        ),
      );
    }

    // Phone: bottom sheet (no change)
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.card,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ShareBody(video: v),
    );
  }
}

class _Target {
  final String name;
  final IconData icon;
  final Color color;
  final String Function(String text, String url) link;
  final bool copyFirst; // Instagram: link copy pannittu app open
  const _Target(
    this.name,
    this.icon,
    this.color,
    this.link, {
    this.copyFirst = false,
  });
}

String _e(String s) => Uri.encodeComponent(s);

final List<_Target> _targets = [
  _Target(
    'WhatsApp',
    Icons.chat_rounded,
    const Color(0xFF25D366),
    (t, u) => 'https://wa.me/?text=${_e('$t $u')}',
  ),
  _Target(
    'Telegram',
    Icons.send_rounded,
    const Color(0xFF229ED9),
    (t, u) => 'https://t.me/share/url?url=${_e(u)}&text=${_e(t)}',
  ),
  _Target(
    'Facebook',
    Icons.facebook_rounded,
    const Color(0xFF1877F2),
    (t, u) => 'https://www.facebook.com/sharer/sharer.php?u=${_e(u)}',
  ),
  _Target(
    'Instagram',
    Icons.camera_alt_rounded,
    const Color(0xFFE4405F),
    (t, u) => 'https://www.instagram.com/direct/inbox/',
    copyFirst: true,
  ),
  _Target(
    'X',
    Icons.close_rounded,
    Colors.black,
    (t, u) => 'https://twitter.com/intent/tweet?text=${_e(t)}&url=${_e(u)}',
  ),
  _Target(
    'LinkedIn',
    Icons.work_rounded,
    const Color(0xFF0A66C2),
    (t, u) => 'https://www.linkedin.com/sharing/share-offsite/?url=${_e(u)}',
  ),
  _Target(
    'Messages',
    Icons.sms_rounded,
    const Color(0xFF34C759),
    (t, u) => 'sms:?body=${_e('$t $u')}',
  ),
  _Target(
    'Email',
    Icons.email_rounded,
    const Color(0xFF6B7280),
    (t, u) => 'mailto:?subject=${_e(t)}&body=${_e(u)}',
  ),
];

class _ShareBody extends StatelessWidget {
  final Video video;
  final bool dialog;
  const _ShareBody({required this.video, this.dialog = false});

  String get _url => video.videoUrl;

  void _toast(BuildContext c, String m) => ScaffoldMessenger.maybeOf(c)
      ?.showSnackBar(
        SnackBar(content: Text(m), duration: const Duration(seconds: 2)),
      );

  Future<void> _copy(BuildContext c) async {
    await Clipboard.setData(ClipboardData(text: _url));
    if (c.mounted) _toast(c, 'Link copied');
  }

  Future<void> _open(BuildContext c, _Target t) async {
    if (t.copyFirst) {
      await Clipboard.setData(ClipboardData(text: _url));
      if (c.mounted) _toast(c, 'Link copied. Paste it in Instagram');
    }
    final ok = await launchUrl(
      Uri.parse(t.link(video.title, _url)),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!ok && !t.copyFirst && c.mounted) {
      await _copy(c);
    }
  }

  Widget _circle(
    BuildContext c,
    String name,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, dialog ? 16 : 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle: bottom sheet-ku mattum
              if (!dialog) ...[
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: .5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Share',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 96,
                      height: 54,
                      child: ThumbImage(url: video.thumbUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          video.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          video.channelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.muted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.start,
                spacing: 6,
                runSpacing: 14,
                children: [
                  for (final t in _targets)
                    _circle(
                      context,
                      t.name,
                      t.icon,
                      t.color,
                      () => _open(context, t),
                    ),
                  _circle(
                    context,
                    'Copy link',
                    Icons.link_rounded,
                    AppColors.accent,
                    () => _copy(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white10
                      : Colors.black.withValues(alpha: .05),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.link_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _url,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.muted, fontSize: 12.5),
                      ),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => _copy(context),
                      child: const Text('Copy'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}