// ignore_for_file: unnecessary_underscores

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../../core/app_theme.dart';
import '../../core/prefs_service.dart';
import '../../core/settings_service.dart';
import '../../core/widgets/thumb_image.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../services/queue_service.dart';
import '../services/video_service.dart';
import '../widgets/comments_sheet.dart';
import '../widgets/video_card.dart';
import '../widgets/video_details.dart';

/// MiniTube responsive video player.
class VideoPlayerScreen extends StatefulWidget {
  final Video video;

  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with WidgetsBindingObserver {
  late VideoPlayerController _c;

  late final Stream<List<Video>> _related = VideoService.feed();

  // One scroll for the whole desktop page (video + details + Up next),
  // so the scrollbar sits at the window's right edge.
  final ScrollController _pageScroll = ScrollController();

  Animation<double>? _secondary;

  bool _fullscreen = false;
  bool _resumeAfterCover = false;

  String? _loadError;

  // Autoplay next + resume support
  List<Video> _relatedList = const [];
  int _lastSavedMs = 0;
  bool _endHandled = false;

  void _onQueue() {
    if (mounted) setState(() {});
  }

  VideoPlayerController _create() {
    final url = widget.video.videoUrl.trim();
    final uri = Uri.tryParse(url);

    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme)) {
      _loadError = 'Invalid video URL: $url';

      // Placeholder controller. Playback is not initialized
      // while the URL is invalid.
      return VideoPlayerController.networkUrl(
        Uri.parse('https://invalid.invalid/video.mp4'),
      );
    }

    _loadError = null;

    return VideoPlayerController.networkUrl(uri);
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    // Queue: the video that is playing now leaves the queue
    QueueService.instance.addListener(_onQueue);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => QueueService.instance.remove(widget.video.id),
    );

    _c = _create();

    if (_loadError == null) {
      unawaited(_initializeController(_c));
    }

    VideoService.registerView(widget.video.id).catchError((_) {});
  }

  // --------------------------------------------------
  // VIDEO INITIALIZATION
  // --------------------------------------------------

  Future<void> _initializeController(VideoPlayerController controller) async {
    try {
      await controller.initialize();

      if (!mounted || controller != _c) return;

      await PrefsService.instance.load();
      SettingsService.instance.load();
      await _applyPrefs(controller);

      if (!mounted || controller != _c) return;

      controller.addListener(_onPlayerTick);
      await controller.play();

      if (!mounted || controller != _c) return;

      setState(() {
        _loadError = null;
      });
    } catch (e) {
      if (!mounted || controller != _c) return;

      setState(() {
        _loadError = e.toString();
      });

      debugPrint('MINITUBE VIDEO ERROR: $e');
      debugPrint('VIDEO URL: ${widget.video.videoUrl}');
    }
  }

  // --------------------------------------------------
  // SETTINGS + RESUME
  // --------------------------------------------------

  // Default speed, loop and resume position
  Future<void> _applyPrefs(VideoPlayerController c) async {
    final speedText = PrefsService.instance.get<String>('playbackSpeed');
    final speed = double.tryParse(speedText.replaceAll('x', '')) ?? 1.0;
    await c.setPlaybackSpeed(speed);
    await c.setLooping(PrefsService.instance.get<bool>('loopVideos'));

    try {
      final sp = await SharedPreferences.getInstance();
      final ms = sp.getInt('resume_${widget.video.id}') ?? 0;
      final total = c.value.duration.inMilliseconds;
      if (ms > 3000 && ms < total - 5000) {
        await c.seekTo(Duration(milliseconds: ms));
      }
    } catch (_) {}
  }

  Future<void> _saveProgress(int ms) async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setInt('resume_${widget.video.id}', ms);
    } catch (_) {}
  }

  Future<void> _clearProgress() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove('resume_${widget.video.id}');
    } catch (_) {}
  }

  // Runs on every player update: saves progress and detects the end
  void _onPlayerTick() {
    final v = _c.value;
    if (!v.isInitialized) return;

    final pos = v.position.inMilliseconds;
    if ((pos - _lastSavedMs).abs() > 5000) {
      _lastSavedMs = pos;
      _saveProgress(pos);
    }

    final ended =
        v.duration > Duration.zero &&
        !v.isPlaying &&
        v.position >= v.duration - const Duration(milliseconds: 300);

    if (ended && !_endHandled) {
      _endHandled = true;
      _clearProgress();
      _autoplayNext();
    }
  }

  void _autoplayNext() {
    if (!mounted || _fullscreen || _relatedList.isEmpty) return;
    // A non-empty queue always plays next, even if Autoplay is off
    if (!SettingsService.instance.autoplay &&
        QueueService.instance.items.isEmpty) {
      return;
    }

    final next = _relatedList.first;
    Navigator.of(context, rootNavigator: true).pushReplacement(
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(video: next)),
    );
  }

  // --------------------------------------------------
  // RETRY VIDEO
  // --------------------------------------------------

  void _retry() {
    final oldController = _c;
    oldController.removeListener(_onPlayerTick);

    _loadError = null;
    _endHandled = false;

    final newController = _create();

    setState(() {
      _c = newController;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldController.dispose();
    });

    if (_loadError == null) {
      unawaited(_initializeController(newController));
    }
  }

  // --------------------------------------------------
  // PAGE COVER HANDLING
  // --------------------------------------------------

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final animation = ModalRoute.of(context)?.secondaryAnimation;

    if (animation != _secondary) {
      _secondary?.removeStatusListener(_onCovered);

      _secondary = animation;

      _secondary?.addStatusListener(_onCovered);
    }
  }

  void _onCovered(AnimationStatus status) {
    if (_fullscreen || !_c.value.isInitialized) return;

    if (status == AnimationStatus.forward) {
      _resumeAfterCover = _c.value.isPlaying;
      _c.pause();
    } else if (status == AnimationStatus.dismissed && _resumeAfterCover) {
      _resumeAfterCover = false;
      _c.play();
    }
  }

  // --------------------------------------------------
  // APP LIFECYCLE
  // --------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _c.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    QueueService.instance.removeListener(_onQueue);
    _pageScroll.dispose();

    _secondary?.removeStatusListener(_onCovered);

    if (_c.value.isInitialized && !_endHandled) {
      _saveProgress(_c.value.position.inMilliseconds);
    }
    _c.removeListener(_onPlayerTick);
    _c.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // FULLSCREEN
  // --------------------------------------------------

  Future<void> _openFullscreen() async {
    if (!_c.value.isInitialized) return;

    _fullscreen = true;

    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);

      if (!mounted) return;

      await Navigator.of(context).push(
        PageRouteBuilder<void>(
          opaque: true,
          transitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (_, __, ___) => _FullscreenPage(
            controller: _c,
            video: widget.video,
            errorMessage: _loadError,
          ),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } finally {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);

      _fullscreen = false;
    }
  }

  Widget _player({bool rounded = false}) {
    return _PlayerView(
      controller: _c,
      video: widget.video,
      errorMessage: _loadError,
      isFullscreen: false,
      rounded: rounded,
      onBack: () => Navigator.maybePop(context),
      onFullscreen: _openFullscreen,
      onRetry: _retry,
    );
  }

  // --------------------------------------------------
  // RELATED VIDEOS
  // --------------------------------------------------

  List<Video> _sortRelated(List<Video> all) {
    final list = all.where((v) => v.id != widget.video.id).toList();

    int score(Video v) => v.category == widget.video.category ? 1 : 0;

    list.sort((a, b) => score(b).compareTo(score(a)));

    // Videos added with "Play next" / "Play all" come first
    final queued = QueueService.instance.items
        .where((q) => q.id != widget.video.id)
        .toList();
    final queuedIds = queued.map((q) => q.id).toSet();
    return [...queued, ...list.where((v) => !queuedIds.contains(v.id))];
  }

  // --------------------------------------------------
  // TOP BAR
  // --------------------------------------------------

  Widget _topBar() {
    return Column(
      children: [
        SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'MiniTube',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  // --------------------------------------------------
  // RELATED COLUMN (no own scroll: the page scrolls)
  // --------------------------------------------------

  Widget _relatedColumn(List<Video> related) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Text(
            'Up next',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        if (related.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'No more videos yet',
              style: TextStyle(color: context.muted),
            ),
          ),
        for (final video in related) VideoCard(video: video, compact: true),
      ],
    );
  }

  // --------------------------------------------------
  // DESKTOP / WIDE LAYOUT
  // --------------------------------------------------

  Widget _wide(List<Video> related, double width) {
    final sideWidth = (width * .27).clamp(340.0, 420.0);

    return SafeArea(
      child: Column(
        children: [
          _topBar(),
          Expanded(
            child: Scrollbar(
              controller: _pageScroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _pageScroll,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1600),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                _player(rounded: true),
                                VideoDetails(
                                  video: widget.video,
                                  showUpNext: false,
                                ),
                                // Web: comments under the video (YouTube style)
                                CommentsSheet(
                                  videoId: widget.video.id,
                                  layout: CommentsLayout.inline,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          SizedBox(
                            width: sideWidth,
                            child: _relatedColumn(related),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MOBILE LAYOUT
  // --------------------------------------------------

  Widget _narrow(List<Video> related) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _player(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 30),
              children: [
                VideoDetails(video: widget.video),
                for (final video in related)
                  VideoCard(video: video, compact: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;

          return StreamBuilder<List<Video>>(
            stream: _related,
            builder: (context, snapshot) {
              final related = _sortRelated(snapshot.data ?? const []);
              _relatedList = related; // used by autoplay next

              return wide ? _wide(related, box.maxWidth) : _narrow(related);
            },
          );
        },
      ),
    );
  }
}

// ==================================================
// FULLSCREEN PAGE
// ==================================================

class _FullscreenPage extends StatelessWidget {
  final VideoPlayerController controller;
  final Video video;
  final String? errorMessage;

  const _FullscreenPage({
    required this.controller,
    required this.video,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _PlayerView(
        controller: controller,
        video: video,
        errorMessage: errorMessage,
        isFullscreen: true,
        onBack: () => Navigator.pop(context),
        onFullscreen: () => Navigator.pop(context),
      ),
    );
  }
}

// ==================================================
// PLAYER UI
// ==================================================

class _PlayerView extends StatefulWidget {
  final VideoPlayerController controller;
  final Video video;
  final String? errorMessage;

  final bool isFullscreen;
  final bool rounded;

  final VoidCallback onBack;
  final VoidCallback onFullscreen;
  final VoidCallback? onRetry;

  const _PlayerView({
    required this.controller,
    required this.video,
    required this.isFullscreen,
    required this.onBack,
    required this.onFullscreen,
    this.errorMessage,
    this.rounded = false,
    this.onRetry,
  });

  @override
  State<_PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<_PlayerView> {
  static const _speeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  final FocusNode _focus = FocusNode();

  Timer? _hideTimer;
  Timer? _tick;
  Timer? _fbTimer;

  bool _controls = true;
  bool _dragging = false;
  bool _lastPlaying = false;

  double _dragMs = 0;

  Duration _pos = Duration.zero;

  Offset _tapPos = Offset.zero;

  int _fbDir = 0;
  int _fbSecs = 0;

  VideoPlayerController get c => widget.controller;

  bool get _desktopLike =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.linux;

  @override
  void initState() {
    super.initState();

    c.addListener(_onValue);

    _tick = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _syncPos(),
    );

    _scheduleHide();
  }

  @override
  void didUpdateWidget(covariant _PlayerView old) {
    super.didUpdateWidget(old);

    if (old.controller != widget.controller) {
      old.controller.removeListener(_onValue);

      widget.controller.addListener(_onValue);

      _lastPlaying = false;
      _pos = Duration.zero;
      _dragging = false;
    }
  }

  @override
  void dispose() {
    c.removeListener(_onValue);

    _hideTimer?.cancel();
    _tick?.cancel();
    _fbTimer?.cancel();

    _focus.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // PLAYBACK STATE
  // --------------------------------------------------

  void _onValue() {
    final playing = c.value.isPlaying;

    if (playing == _lastPlaying) return;

    _lastPlaying = playing;

    if (playing) {
      _scheduleHide();
    } else {
      _hideTimer?.cancel();

      if (mounted) {
        setState(() => _controls = true);
      }
    }
  }

  Future<void> _syncPos() async {
    if (!mounted || _dragging) return;

    final value = c.value;

    if (!value.isInitialized || !value.isPlaying) {
      return;
    }

    final position = await c.position;

    if (position != null && mounted && !_dragging) {
      setState(() => _pos = position);
    }
  }

  Duration get _position {
    final value = c.value;

    if (_dragging) {
      return Duration(milliseconds: _dragMs.round());
    }

    return value.isPlaying ? _pos : value.position;
  }

  bool _ended(VideoPlayerValue value) {
    return value.isInitialized &&
        value.duration > Duration.zero &&
        !value.isPlaying &&
        value.position >= value.duration - const Duration(milliseconds: 300);
  }

  void _poke() {
    if (!_controls) {
      setState(() => _controls = true);
    }

    _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();

    if (!c.value.isPlaying || _dragging) return;

    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && c.value.isPlaying && !_dragging) {
        setState(() => _controls = false);
      }
    });
  }

  // --------------------------------------------------
  // PLAY / PAUSE
  // --------------------------------------------------

  Future<void> _toggle() async {
    final value = c.value;

    if (!value.isInitialized || value.hasError) {
      return;
    }

    try {
      if (value.isPlaying) {
        await c.pause();
      } else {
        if (_ended(value)) {
          await c.seekTo(Duration.zero);
        }

        await c.play();
      }
    } catch (e) {
      debugPrint('Playback action error: $e');
    }

    if (mounted) _poke();
  }

  // --------------------------------------------------
  // SEEK
  // --------------------------------------------------

  void _seekBy(int seconds) {
    final value = c.value;

    if (!value.isInitialized) return;

    var target = _position + Duration(seconds: seconds);

    if (target < Duration.zero) {
      target = Duration.zero;
    }

    if (target > value.duration) {
      target = value.duration;
    }

    c.seekTo(target);

    setState(() => _pos = target);

    _poke();
  }

  // --------------------------------------------------
  // VOLUME
  // --------------------------------------------------

  void _toggleMute() {
    if (!c.value.isInitialized) return;

    c.setVolume(c.value.volume == 0 ? 1 : 0);

    _poke();
  }

  // --------------------------------------------------
  // SEEK FEEDBACK
  // --------------------------------------------------

  void _showSeekFeedback(int direction) {
    _fbTimer?.cancel();

    setState(() {
      if (_fbDir != direction) {
        _fbSecs = 0;
      }

      _fbDir = direction;
      _fbSecs += 10;
    });

    _fbTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _fbDir = 0;
          _fbSecs = 0;
        });
      }
    });
  }

  // --------------------------------------------------
  // TOUCH / MOUSE
  // --------------------------------------------------

  void _onTap() {
    _focus.requestFocus();

    if (_desktopLike) {
      _toggle();
    } else if (_controls && c.value.isPlaying) {
      setState(() => _controls = false);
    } else {
      _poke();
    }
  }

  void _onDoubleTap() {
    if (_desktopLike) {
      widget.onFullscreen();
      return;
    }

    final box = context.findRenderObject() as RenderBox?;

    final width = box?.size.width ?? 1;

    if (_tapPos.dx < width * .4) {
      _seekBy(-10);
      _showSeekFeedback(-1);
    } else if (_tapPos.dx > width * .6) {
      _seekBy(10);
      _showSeekFeedback(1);
    } else {
      _toggle();
    }
  }

  // --------------------------------------------------
  // KEYBOARD SHORTCUTS
  // --------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.keyK) {
      _toggle();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _seekBy(-5);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _seekBy(5);
    } else if (key == LogicalKeyboardKey.keyJ) {
      _seekBy(-10);
    } else if (key == LogicalKeyboardKey.keyL) {
      _seekBy(10);
    } else if (key == LogicalKeyboardKey.keyM) {
      _toggleMute();
    } else if (key == LogicalKeyboardKey.keyF) {
      widget.onFullscreen();
    } else if (key == LogicalKeyboardKey.escape && widget.isFullscreen) {
      widget.onFullscreen();
    } else {
      return KeyEventResult.ignored;
    }

    return KeyEventResult.handled;
  }

  // --------------------------------------------------
  // BUTTON
  // --------------------------------------------------

  Widget _roundBtn(
    IconData icon,
    double size,
    VoidCallback onTap, {
    String? tooltip,
  }) {
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        iconSize: size,
        color: Colors.white,
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }

  String _speedLabel(double speed) {
    return speed == speed.roundToDouble() ? '${speed.toInt()}x' : '${speed}x';
  }

  // --------------------------------------------------
  // SPEED MENU
  // --------------------------------------------------

  Widget _speedMenu(VideoPlayerValue value) {
    return PopupMenuButton<double>(
      tooltip: 'Playback speed',
      initialValue: value.playbackSpeed,
      onOpened: () => _hideTimer?.cancel(),
      onCanceled: _scheduleHide,
      onSelected: (speed) {
        c.setPlaybackSpeed(speed);
        _scheduleHide();
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (_) => [
        for (final speed in _speeds)
          PopupMenuItem(
            value: speed,
            child: Text(speed == 1.0 ? 'Normal' : _speedLabel(speed)),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.speed_rounded, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              _speedLabel(value.playbackSpeed),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SEEK BAR
  // --------------------------------------------------

  Widget _seekBar(VideoPlayerValue value) {
    final maxMs = value.duration.inMilliseconds <= 0
        ? 1.0
        : value.duration.inMilliseconds.toDouble();

    final posMs = _position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

    final bufferedMs = value.buffered.isEmpty
        ? 0.0
        : value.buffered.last.end.inMilliseconds.toDouble();

    return SizedBox(
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 0,
            child: Container(
              height: 3,
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
              child: FractionallySizedBox(
                widthFactor: (bufferedMs / maxMs).clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white38,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              trackShape: _FullWidthTrackShape(),
              activeTrackColor: AppColors.accent,
              inactiveTrackColor: Colors.transparent,
              thumbColor: AppColors.accent,
              overlayColor: AppColors.accent.withValues(alpha: .2),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: posMs,
              min: 0,
              max: maxMs,
              onChangeStart: (_) {
                _hideTimer?.cancel();

                setState(() {
                  _dragging = true;
                  _dragMs = posMs;
                });
              },
              onChanged: (value) {
                setState(() => _dragMs = value);
              },
              onChangeEnd: (value) {
                final target = Duration(milliseconds: value.round());

                c.seekTo(target);

                setState(() {
                  _dragging = false;
                  _pos = target;
                });

                _scheduleHide();
              },
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PLAYER CONTROLS OVERLAY
  // --------------------------------------------------

  Widget _overlay(VideoPlayerValue value) {
    final ended = _ended(value);
    final muted = value.volume == 0;

    final gap = widget.isFullscreen ? 36.0 : 22.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: .55),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: .7),
                ],
                stops: const [0, .3, .6, 1],
              ),
            ),
          ),
        ),

        // Top controls
        Positioned(
          top: 8,
          left: 60,
          right: 8,
          child: Row(
            children: [
              if (widget.isFullscreen)
                Expanded(
                  child: Text(
                    widget.video.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const Spacer(),
              _speedMenu(value),
            ],
          ),
        ),

        // Center controls
        Center(
          child: value.isBuffering
              ? const SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _roundBtn(
                      Icons.replay_10_rounded,
                      30,
                      () => _seekBy(-10),
                      tooltip: 'Rewind 10 seconds',
                    ),
                    SizedBox(width: gap),
                    _roundBtn(
                      ended
                          ? Icons.replay_rounded
                          : value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      46,
                      _toggle,
                      tooltip: ended
                          ? 'Replay'
                          : value.isPlaying
                          ? 'Pause'
                          : 'Play',
                    ),
                    SizedBox(width: gap),
                    _roundBtn(
                      Icons.forward_10_rounded,
                      30,
                      () => _seekBy(10),
                      tooltip: 'Forward 10 seconds',
                    ),
                  ],
                ),
        ),

        // Bottom controls
        Positioned(
          left: 12,
          right: 12,
          bottom: 2,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _seekBar(value),
              Row(
                children: [
                  Text(
                    '${fmtDuration(_position)} / ${fmtDuration(value.duration)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: muted ? 'Unmute' : 'Mute',
                    visualDensity: VisualDensity.compact,
                    color: Colors.white,
                    icon: Icon(
                      muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                    onPressed: _toggleMute,
                  ),
                  IconButton(
                    tooltip: widget.isFullscreen
                        ? 'Exit full screen'
                        : 'Full screen',
                    visualDensity: VisualDensity.compact,
                    color: Colors.white,
                    icon: Icon(
                      widget.isFullscreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                    ),
                    onPressed: widget.onFullscreen,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // SEEK FEEDBACK
  // --------------------------------------------------

  Widget _seekFeedback() {
    if (_fbDir == 0) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Align(
        alignment: Alignment(_fbDir < 0 ? -.65 : .65, 0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _fbDir < 0
                    ? Icons.fast_rewind_rounded
                    : Icons.fast_forward_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(height: 2),
              Text(
                '$_fbSecs seconds',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // ERROR / LOADING STATE
  // --------------------------------------------------

  Widget _stateView(VideoPlayerValue value) {
    final hasError = value.hasError || widget.errorMessage != null;

    if (hasError) {
      final error =
          widget.errorMessage ??
          value.errorDescription ??
          'Unknown video playback error';

      return Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: Colors.white70,
                size: 44,
              ),
              const SizedBox(height: 12),
              const Text(
                'This video can’t be played right now.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),

              // Actual playback error
              SelectableText(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.orangeAccent,
                  fontSize: 11,
                ),
              ),

              const SizedBox(height: 8),

              // Actual video URL for debugging
              SelectableText(
                widget.video.videoUrl,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),

              const SizedBox(height: 16),

              if (widget.onRetry != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                  ),
                  onPressed: widget.onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry Video'),
                ),
            ],
          ),
        ),
      );
    }

    // Loading state
    return Stack(
      fit: StackFit.expand,
      children: [
        ThumbImage(url: widget.video.thumbUrl),
        Container(color: Colors.black45),
        const Center(child: CircularProgressIndicator(color: Colors.white)),
      ],
    );
  }

  // --------------------------------------------------
  // PLAYER STACK
  // --------------------------------------------------

  Widget _stack(VideoPlayerValue value) {
    final ready = value.isInitialized && !value.hasError;

    final fraction = value.duration.inMilliseconds <= 0
        ? 0.0
        : (_position.inMilliseconds / value.duration.inMilliseconds).clamp(
            0.0,
            1.0,
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        if (ready)
          Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio > 0 ? value.aspectRatio : 16 / 9,
              child: VideoPlayer(c),
            ),
          )
        else
          _stateView(value),

        if (ready) ...[
          // Gesture layer
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _onTap,
              onDoubleTapDown: (details) {
                _tapPos = details.localPosition;
              },
              onDoubleTap: _onDoubleTap,
            ),
          ),

          _seekFeedback(),

          // Hidden controls progress
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _controls ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 3,
                  color: AppColors.accent,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
          ),

          // Player controls
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _controls ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_controls,
                child: _overlay(value),
              ),
            ),
          ),
        ],

        // Back button
        Positioned(
          top: 8,
          left: 8,
          child: AnimatedOpacity(
            opacity: _controls || !ready ? 1 : .55,
            duration: const Duration(milliseconds: 200),
            child: _roundBtn(
              widget.isFullscreen
                  ? Icons.fullscreen_exit_rounded
                  : Icons.arrow_back_rounded,
              24,
              widget.onBack,
              tooltip: widget.isFullscreen ? 'Exit full screen' : 'Back',
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: MouseRegion(
        onHover: (_) => _poke(),
        cursor: (!_controls && c.value.isPlaying)
            ? SystemMouseCursors.none
            : MouseCursor.defer,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: c,
          builder: (context, value, _) {
            final content = Container(
              color: Colors.black,
              child: _stack(value),
            );

            if (widget.isFullscreen) {
              return content;
            }

            return ClipRRect(
              borderRadius: BorderRadius.circular(widget.rounded ? 14 : 0),
              child: AspectRatio(aspectRatio: 16 / 9, child: content),
            );
          },
        ),
      ),
    );
  }
}

// ==================================================
// FULL WIDTH SLIDER TRACK
// ==================================================

class _FullWidthTrackShape extends RoundedRectSliderTrackShape {
  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight ?? 3;

    final top = offset.dy + (parentBox.size.height - height) / 2;

    return Rect.fromLTWH(offset.dx, top, parentBox.size.width, height);
  }
}