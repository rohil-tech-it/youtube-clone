import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../widgets/download_action.dart';
import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../../core/widgets/avatar_ring.dart';
import '../widgets/comments_sheet.dart';
import '../widgets/share_sheet.dart';
import '../../core/widgets/states.dart';
import '../widgets/subscribe_button.dart';
import '../../core/widgets/thumb_image.dart';
import 'upload_screen.dart';

/// Mute state shared by every short.
final ValueNotifier<bool> _shortsMuted = ValueNotifier(false);

/// Below this width (phones) a short fills the whole screen.
/// From this width up it is a centred 9:16 card with the action buttons beside it.
const double _kCardBreak = 600;

/// From this width up the up / down arrow buttons are shown.
const double _kArrowsBreak = 900;

// YouTube-like Shorts card sizing (card 380 x 676, rail buttons 48).
const double _kCardMaxW = 380;
const double _kCardTopGap = 24;
const double _kCardBotGap = 24;
const double _kRailW = 64;
const double _kRailGap = 12;

// Web comments side panel (YouTube Shorts style)
const double _kPanelW = 400;
const double _kPanelGap = 16;

class ShortsScreen extends StatefulWidget {
  final bool active;
  const ShortsScreen({super.key, this.active = true});

  /// Set a short's id here (e.g. from the Home "Shorts" shelf) to open
  /// the Shorts screen at that short.
  static final ValueNotifier<String?> openId = ValueNotifier(null);
  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  late final Stream<List<Video>> _shorts = VideoService.shorts();
  final PageController _page = PageController();
  final FocusNode _focus = FocusNode(debugLabel: 'shorts');
  int _current = 0;
  int _count = 0;
  List<Video> _list = const [];

  /// Web: comments side panel open beside the current short.
  bool _panelOpen = false;

  @override
  void initState() {
    super.initState();
    ShortsScreen.openId.addListener(_onOpenId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  /// Jump to the short picked on the Home shelf.
  void _onOpenId() {
    final id = ShortsScreen.openId.value;
    if (id == null || !mounted) return;
    final i = _list.indexWhere((v) => v.id == id);
    if (i < 0) return; // list not loaded yet: build() tries again
    ShortsScreen.openId.value = null;
    if (_page.hasClients) {
      _page.jumpToPage(i);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page.hasClients) _page.jumpToPage(i);
      });
    }
    setState(() => _current = i);
  }

  void _toggleComments(Video v, bool canPanel) {
    if (canPanel) {
      setState(() => _panelOpen = !_panelOpen);
    } else {
      CommentsSheet.show(context, v.id);
    }
  }

  @override
  void didUpdateWidget(ShortsScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    ShortsScreen.openId.removeListener(_onOpenId);
    _focus.dispose();
    _page.dispose();
    super.dispose();
  }

  void _go(int to, int count) {
    if (to < 0 || to >= count) return;
    _page.animateToPage(
      to,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (!widget.active || e is! KeyDownEvent) return KeyEventResult.ignored;

    // Esc closes the comments panel
    if (e.logicalKey == LogicalKeyboardKey.escape && _panelOpen) {
      setState(() => _panelOpen = false);
      _focus.requestFocus();
      return KeyEventResult.handled;
    }

    // Typing in the comment box: arrow keys must not change the short
    if (!_focus.hasPrimaryFocus || _count < 2) return KeyEventResult.ignored;

    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      _go(_current + 1, _count);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      _go(_current - 1, _count);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------
  // Pieces
  // ---------------------------------------------------------------
  Widget _glassButton(IconData i, VoidCallback? onTap) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: Colors.black38,
        shape: BoxShape.circle,
      ),
      child: Icon(i, color: Colors.white, size: 22),
    ),
  );

  Widget _navBtn(IconData icon, bool visible, VoidCallback onTap) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Visibility(
      visible: visible,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Material(
          color: dark
              ? Colors.white.withValues(alpha: .12)
              : Colors.black.withValues(alpha: .08),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                icon,
                color: dark ? Colors.white : Colors.black87,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, color: Colors.white54, size: 64),
          const SizedBox(height: 14),
          const Text(
            'No Shorts yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Turn on "Upload as Short" when you upload a video.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
            onPressed: () => Navigator.of(
              context,
              rootNavigator: true,
            ).push(MaterialPageRoute(builder: (_) => const UploadScreen())),
            icon: const Icon(Icons.cloud_upload_rounded),
            label: const Text('Upload a Short'),
          ),
        ],
      ),
    ),
  );

  /// The vertical pager. Works with touch, stylus, trackpad AND mouse drag.
  Widget _pages(
    List<Video> list, {
    required bool framed,
    required double bottomInset,
  }) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.stylus,
          PointerDeviceKind.trackpad,
        },
      ),
      child: PageView.builder(
        controller: _page,
        scrollDirection: Axis.vertical,
        itemCount: list.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, i) => _ShortPage(
          key: ValueKey(list[i].id),
          video: list[i],
          active: widget.active && i == _current,
          framed: framed,
          bottomInset: bottomInset,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------
  // Tablet / desktop: centred 9:16 card + buttons beside it + arrows
  // ---------------------------------------------------------------
  Widget _card(List<Video> list, int cur, BoxConstraints c) {
    final inset = MediaQuery.of(context).padding.bottom;

    final availH =
        (c.hasBoundedHeight
            ? c.maxHeight
            : MediaQuery.of(context).size.height) -
        inset;
    final availW = c.hasBoundedWidth
        ? c.maxWidth
        : MediaQuery.of(context).size.width;
    // Web / desktop: comments open in a side panel beside the short
    final canPanel = availW >= kCommentsWideBreak;
    final panel = _panelOpen && canPanel;
    final panelSpace = panel ? _kPanelGap + _kPanelW : 0.0;

    // With the panel open, hide the arrows when they would cover it
    final showArrows =
        c.maxWidth >= _kArrowsBreak &&
        list.length > 1 &&
        (!panel || c.maxWidth >= 1100);

    // Height first (like YouTube), then width from 9:16
    double cardH = math.max(320.0, availH - _kCardTopGap - _kCardBotGap);
    double cardW = cardH * 9 / 16;

    // Width limit, then recompute height so the ratio stays 9:16
    final maxW = math.max(
      180.0,
      availW - _kRailGap - _kRailW - 16 - panelSpace,
    );
    cardW = math.min(math.min(cardW, maxW), _kCardMaxW);
    cardH = cardW * 16 / 9;

    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: inset),
          child: Align(
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: cardW,
                  height: cardH,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ColoredBox(
                      color: Colors.black,
                      child: _pages(list, framed: true, bottomInset: 0),
                    ),
                  ),
                ),
                const SizedBox(width: _kRailGap),
                SizedBox(
                  width: _kRailW,
                  height: cardH,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: _ActionRail(
                        key: ValueKey(list[cur].id),
                        video: list[cur],
                        outside: true,
                        commentsOpen: panel,
                        onComments: () => _toggleComments(list[cur], canPanel),
                      ),
                    ),
                  ),
                ),
                if (panel) ...[
                  const SizedBox(width: _kPanelGap),
                  SizedBox(
                    width: _kPanelW,
                    height: cardH,
                    child: Material(
                      color: context.card,
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: CommentsSheet(
                        key: ValueKey('comments-${list[cur].id}'),
                        videoId: list[cur].id,
                        layout: CommentsLayout.panel,
                        onClose: () {
                          setState(() => _panelOpen = false);
                          _focus.requestFocus();
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Up / Down arrows: Shorts area-oda right edge, vertical centre
        if (showArrows)
          Positioned(
            right: 32,
            top: 0,
            bottom: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _navBtn(
                    Icons.arrow_upward_rounded,
                    cur > 0,
                    () => _go(cur - 1, list.length),
                  ),
                  _navBtn(
                    Icons.arrow_downward_rounded,
                    cur < list.length - 1,
                    () => _go(cur + 1, list.length),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------
  // Phone: full screen, buttons on top of the video
  // ---------------------------------------------------------------
  Widget _phone(List<Video> list, int cur) {
    final inset = MediaQuery.of(context).padding.bottom;

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        children: [
          _pages(list, framed: false, bottomInset: inset),
          Positioned(
            right: 12,
            bottom: inset + 30,
            child: _ActionRail(
              key: ValueKey(list[cur].id),
              video: list[cur],
              outside: false,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 0),
              child: Row(
                children: [
                  const Text(
                    'Shorts',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.5,
                    ),
                  ),
                  const Spacer(),
                  ValueListenableBuilder<bool>(
                    valueListenable: _shortsMuted,
                    builder: (_, muted, __) => _glassButton(
                      muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      () => _shortsMuted.value = !_shortsMuted.value,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: Listener(
        onPointerDown: (_) => _focus.requestFocus(),
        child: StreamBuilder<List<Video>>(
          stream: _shorts,
          builder: (context, snap) {
            if (snap.hasError) {
              return const ColoredBox(
                color: Colors.black,
                child: Center(
                  child: Text(
                    'Could not load Shorts',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }
            if (!snap.hasData) {
              return const ColoredBox(
                color: Colors.black,
                child: LoadingView(),
              );
            }
            final list = snap.data!;
            _count = list.length;
            _list = list;
            if (ShortsScreen.openId.value != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) => _onOpenId());
            }
            if (list.isEmpty) {
              return ColoredBox(color: Colors.black, child: _empty(context));
            }
            final cur = math.min(_current, list.length - 1);

            // Space this screen really gets (not the window)
            return LayoutBuilder(
              builder: (context, c) => c.maxWidth >= _kCardBreak
                  ? _card(list, cur, c)
                  : _phone(list, cur),
            );
          },
        ),
      ),
    );
  }
}

// =====================================================================
// Like / Comment / Share / Download buttons
// =====================================================================
class _ActionRail extends StatefulWidget {
  final Video video;
  final bool outside; // true = shown beside the card (tablet / desktop)

  /// Web: called instead of opening the bottom sheet.
  final VoidCallback? onComments;

  /// Web: comments panel is open (button shown highlighted).
  final bool commentsOpen;

  const _ActionRail({
    super.key,
    required this.video,
    required this.outside,
    this.onComments,
    this.commentsOpen = false,
  });
  @override
  State<_ActionRail> createState() => _ActionRailState();
}

class _ActionRailState extends State<_ActionRail> {
  late final Stream<bool> _liked = VideoService.isLiked(widget.video.id);
  late final Stream<Video?> _live = VideoService.videoStream(widget.video.id);

  Widget _btn(IconData i, String t, {VoidCallback? onTap, Color? color}) {
    final out = widget.outside;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = out ? (dark ? Colors.white : Colors.black87) : Colors.white;
    final bg = out
        ? (dark
              ? Colors.white.withValues(alpha: .12)
              : Colors.black.withValues(alpha: .07))
        : Colors.black38;
    final size = out ? 48.0 : 44.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(i, color: color ?? fg, size: 24),
            ),
            if (t.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                t,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return StreamBuilder<Video?>(
      stream: _live,
      builder: (context, vs) {
        final live = vs.data ?? v;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StreamBuilder<bool>(
              stream: _liked,
              builder: (_, s) {
                final on = s.data ?? false;
                return _btn(
                  on ? Icons.favorite : Icons.favorite_border,
                  fmtCount(live.likes),
                  color: on ? AppColors.accent : null,
                  onTap: () => VideoService.toggleLike(v.id, on),
                );
              },
            ),
            _btn(
              widget.commentsOpen
                  ? Icons.chat_bubble_rounded
                  : Icons.chat_bubble_outline_rounded,
              'Comments',
              color: widget.commentsOpen ? AppColors.accent : null,
              onTap: widget.onComments ?? () => CommentsSheet.show(context, v.id),
            ),
            _btn(
              Icons.shortcut_rounded,
              'Share',
              onTap: () => ShareSheet.show(context, v),
            ),
            _btn(
              Icons.download_rounded,
              'Download',
              onTap: () => downloadVideo(context, v),
            ),
            if (widget.outside)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: AvatarRing(url: v.channelAvatar, size: 40),
              ),
          ],
        );
      },
    );
  }
}

// =====================================================================
// Single short (video + info)
// =====================================================================
class _ShortPage extends StatefulWidget {
  final Video video;
  final bool active;

  /// true = inside the tablet / desktop card, false = full-screen phone.
  final bool framed;

  /// Phone only: space at the bottom that the floating bar covers.
  final double bottomInset;

  const _ShortPage({
    super.key,
    required this.video,
    required this.active,
    required this.framed,
    required this.bottomInset,
  });
  @override
  State<_ShortPage> createState() => _ShortPageState();
}

class _ShortPageState extends State<_ShortPage> {
  VideoPlayerController? _c;
  bool _paused = false, _counted = false, _failed = false, _loading = false;

  @override
  void initState() {
    super.initState();
    _shortsMuted.addListener(_applyVolume);
    if (widget.active) _init();
  }

  @override
  void didUpdateWidget(_ShortPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _paused = false;
      final c = _c;
      if (c == null) {
        _init();
      } else if (_failed) {
        _retry();
      } else if (c.value.isInitialized) {
        _play(c);
      }
    } else if (!widget.active && old.active) {
      _c?.pause();
      _c?.seekTo(Duration.zero);
    }
  }

  void _applyVolume() {
    _c?.setVolume(_shortsMuted.value ? 0 : 1);
    if (mounted) setState(() {});
  }

  /// Browsers may block autoplay with sound until the user interacts with the page,
  /// so retry muted if that happens.
  Future<void> _play(VideoPlayerController c) async {
    try {
      await c.play();
    } catch (_) {
      try {
        _shortsMuted.value = true;
        await c.play();
      } catch (_) {}
    }
  }

  Future<void> _init() async {
    if (_loading) return;
    _loading = true;
    _failed = false;

    final c = VideoPlayerController.networkUrl(
      Uri.parse(widget.video.videoUrl),
    );
    _c = c;
    try {
      await c.initialize();
      if (!mounted) return; // State.dispose() already disposed the controller
      // A video the browser cannot decode (some HEVC files) has no picture size.
      if (c.value.size.isEmpty) throw StateError('Video has no picture');
      await c.setLooping(true);
      await c.setVolume(_shortsMuted.value ? 0 : 1);
      setState(() {});
      if (widget.active) await _play(c);
      if (!_counted) {
        _counted = true;
        VideoService.registerView(widget.video.id).catchError((_) {});
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _loading = false;
    }
  }

  void _retry() {
    _c?.dispose();
    _c = null;
    setState(() => _failed = false);
    _init();
  }

  @override
  void dispose() {
    _shortsMuted.removeListener(_applyVolume);
    _c?.dispose();
    super.dispose();
  }

  void _toggle() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return;
    setState(() => _paused = !_paused);
    _paused ? c.pause() : c.play();
  }

  void _mute() => _shortsMuted.value = !_shortsMuted.value;

  Widget _ctl(IconData i, VoidCallback? onTap) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: Colors.black38,
        shape: BoxShape.circle,
      ),
      child: Icon(i, color: Colors.white, size: 22),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    final framed = widget.framed;
    final inset = widget.bottomInset;
    final muted = _shortsMuted.value;

    final c = _c;
    final VideoPlayerController? ctrl =
        (c != null && c.value.isInitialized && !_failed) ? c : null;

    // Portrait video = cover, landscape video = contain (never cropped).
    Widget picture;
    if (ctrl != null) {
      final landscape = ctrl.value.size.width >= ctrl.value.size.height;
      picture = ClipRect(
        child: FittedBox(
          fit: landscape ? BoxFit.contain : BoxFit.cover,
          child: SizedBox(
            width: ctrl.value.size.width,
            height: ctrl.value.size.height,
            child: VideoPlayer(ctrl),
          ),
        ),
      );
    } else {
      picture = ThumbImage(url: v.thumbUrl);
    }

    return GestureDetector(
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          picture,

          // First load
          if (ctrl == null && !_failed && widget.active)
            const Center(
              child: CircularProgressIndicator(color: Colors.white54),
            ),

          // Buffering while playing
          if (ctrl != null)
            ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: ctrl,
              builder: (_, val, __) => val.isBuffering
                  ? const Center(
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white70,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

          // Readability gradient
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: .30),
                  Colors.transparent,
                  Colors.black.withValues(alpha: .80),
                ],
                stops: const [0, .45, 1],
              ),
            ),
          ),

          // Video could not be played
          if (_failed)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.white70,
                    size: 44,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "This video can't be played",
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  TextButton(onPressed: _retry, child: const Text('Retry')),
                ],
              ),
            ),

          if (_paused && !framed)
            const Center(
              child: Icon(
                Icons.play_arrow_rounded,
                color: Colors.white70,
                size: 90,
              ),
            ),

          // Card layout: top controls
          if (framed)
            Positioned(
              top: 12,
              left: 12,
              child: Row(
                children: [
                  _ctl(
                    _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    _toggle,
                  ),
                  const SizedBox(width: 8),
                  _ctl(
                    muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    _mute,
                  ),
                ],
              ),
            ),

          // Channel info + title
          Positioned(
            left: 16,
            right: framed ? 16 : 90,
            bottom: framed ? 22 : inset + 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    AvatarRing(url: v.channelAvatar, size: 36, ring: true),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        '@${v.channelName.replaceAll(' ', '').toLowerCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SubscribeButton(
                      channelId: v.channelId,
                      name: v.channelName,
                      avatar: v.channelAvatar,
                      onDark: true,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  v.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${fmtCount(v.views)} views  •  ${timeAgo(v.createdAt)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),

          // Progress bar
          if (ctrl != null)
            Positioned(
              left: framed ? 0 : 16,
              right: framed ? 0 : 16,
              bottom: framed ? 0 : inset + 12,
              child: VideoProgressIndicator(
                ctrl,
                allowScrubbing: true,
                padding: EdgeInsets.zero,
                colors: const VideoProgressColors(
                  playedColor: AppColors.accent,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
        ],
      ),
    );
  }
}