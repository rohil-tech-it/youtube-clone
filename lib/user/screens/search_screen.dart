// ignore_for_file: unnecessary_underscores, use_build_context_synchronously

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/app_theme.dart';
import '../../core/widgets/states.dart';
import '../../data/format.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../widgets/video_card.dart';

/// Window width from which the desktop shell (with its own top search bar)
/// is shown. Keep this equal to the breakpoint your shell uses.
const double _kDesktopShell = 900;

class SearchScreen extends StatefulWidget {
  final String? initialQuery;
  const SearchScreen({super.key, this.initialQuery});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _recentsKey = 'search_recents';
  static const _maxRecents = 8;

  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  // Voice Search variables
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  late final Stream<List<Video>> _feed = VideoService.feed();
  String _query = '';
  String _filter = 'All';
  List<String> _recents = const [];

  static const _filters = ['All', 'Videos', 'Shorts'];

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuery?.trim() ?? '';
    if (q.isNotEmpty) {
      _ctrl.text = q;
      _query = q;
    }
    _loadRecents();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_ctrl.text.isEmpty && !_isDesktop) _focus.requestFocus();
    });
  }

  // When the desktop top bar searches again, it passes a new initialQuery.
  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    final q = widget.initialQuery?.trim() ?? '';
    final oldQ = old.initialQuery?.trim() ?? '';
    if (q != oldQ) {
      _ctrl.text = q;
      setState(() => _query = q);
      if (q.isNotEmpty) _saveRecent(q);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    _speech.stop(); // Stop listening if screen is closed
    super.dispose();
  }

  bool get _isDesktop => MediaQuery.of(context).size.width >= _kDesktopShell;

  // ------------------------------------------------------------ Voice Search
  Future<void> _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) {
          if (val == 'done' || val == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (val) {
          if (mounted) setState(() => _isListening = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Microphone error: ${val.errorMsg}')),
          );
        },
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
            if (mounted) {
              setState(() {
                _ctrl.text = val.recognizedWords;
                _query = val.recognizedWords;
              });
            }
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone not available or permission denied.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
      if (_ctrl.text.trim().isNotEmpty) _submit(_ctrl.text);
    }
  }

  // ------------------------------------------------------------ Recents (Dynamic)
  Future<void> _loadRecents() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _recents = prefs.getStringList(_recentsKey) ?? const []);
  }

  Future<void> _saveRecent(String q) async {
    final value = q.trim();
    if (value.isEmpty) return;
    final next = <String>[
      value,
      ..._recents.where((e) => e.toLowerCase() != value.toLowerCase()),
    ].take(_maxRecents).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentsKey, next);
    if (mounted) setState(() => _recents = next);
  }

  Future<void> _clearRecents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentsKey);
    if (mounted) setState(() => _recents = const []);
  }

  void _removeRecent(String q) async {
    final next = _recents.where((e) => e != q).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentsKey, next);
    if (mounted) setState(() => _recents = next);
  }

  // ------------------------------------------------------------ Query Handlers
  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = v.trim());
    });
  }

  void _submit(String v) {
    _debounce?.cancel();
    final q = v.trim();
    setState(() => _query = q);
    _focus.unfocus();
    _saveRecent(q);
  }

  void _setQuery(String v) {
    _ctrl.text = v;
    _ctrl.selection = TextSelection.collapsed(offset: v.length);
    _submit(v);
  }

  List<Video> _apply(List<Video> all) {
    final k = _query.toLowerCase();
    Iterable<Video> list = all;
    if (_filter == 'Videos') list = list.where((v) => !v.isShort);
    if (_filter == 'Shorts') list = list.where((v) => v.isShort);
    if (k.isEmpty) return list.toList();
    return list.where((v) {
      return v.title.toLowerCase().contains(k) ||
          v.channelName.toLowerCase().contains(k) ||
          v.category.toLowerCase().contains(k);
    }).toList();
  }

  // ------------------------------------------------------------ Trending (Dynamic)
  List<Video> _trending(List<Video> all, {int take = 5}) {
    final sorted = List<Video>.of(all)
      ..sort((a, b) => b.views.compareTo(a.views));
    return sorted.take(take).toList();
  }

  @override
  Widget build(BuildContext context) {
    // Desktop: the shell's top bar is the only search bar.
    final desktop = MediaQuery.of(context).size.width >= _kDesktopShell;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200), // Web Limit
            child: Column(
              children: [
                if (!desktop) _searchBar(context),
                _filterRow(context),
                const Divider(height: 1),
                Expanded(
                  child: StreamBuilder<List<Video>>(
                    stream: _feed,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Failed to load',
                          subtitle: '${snap.error}',
                        );
                      }
                      if (!snap.hasData) return const LoadingView();

                      if (_query.isEmpty) {
                        return _emptyLanding(context, _trending(snap.data!));
                      }

                      final results = _apply(snap.data!);
                      if (results.isEmpty) {
                        return EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No results for "$_query"',
                          subtitle: 'Try different keywords or filters.',
                        );
                      }

                      // Responsive Grid Layout for Search Results
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          int crossAxisCount = 1;
                          if (constraints.maxWidth > 900) {
                            crossAxisCount = 3;
                          } else if (constraints.maxWidth > 600) {
                            crossAxisCount = 2;
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: 16,
                                  crossAxisSpacing: 16,
                                  childAspectRatio: constraints.maxWidth > 600
                                      ? 1.1
                                      : 1.25,
                                ),
                            itemCount: results.length,
                            itemBuilder: (_, i) =>
                                VideoCard(video: results[i], compact: true),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- Search Bar
  Widget _searchBar(BuildContext context) {
    final dark = context.isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Row(
        children: [
          // Back Button
          SizedBox(
            width: 40,
            height: 46,
            child: IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
              icon: Icon(
                Icons.arrow_back_rounded,
                size: 23,
                color: dark ? Colors.white : Colors.black87,
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Modern Search Field
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: dark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.muted.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 13),

                  Icon(Icons.search_rounded, size: 21, color: context.muted),

                  const SizedBox(width: 9),

                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      textInputAction: TextInputAction.search,
                      onChanged: _onChanged,
                      onSubmitted: _submit,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: dark ? Colors.white : Colors.black87,
                      ),
                      cursorColor: AppColors.accent,
                      decoration: InputDecoration(
                        hintText: 'Search videos, channels...',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: context.muted,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),

                  // Clear Button
                  if (_ctrl.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear search',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: context.muted,
                      ),
                      onPressed: () {
                        _ctrl.clear();
                        _submit('');
                        _focus.requestFocus();
                      },
                    ),

                  const SizedBox(width: 5),
                ],
              ),
            ),
          ),

          const SizedBox(width: 9),

          // Voice Search Button
          Material(
            color: _isListening
                ? Colors.red.withValues(alpha: 0.12)
                : (dark
                      ? Colors.white.withValues(alpha: 0.07)
                      : Colors.grey.shade100),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _listen,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  size: 22,
                  color: _isListening
                      ? Colors.red
                      : (dark ? Colors.white : Colors.black87),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Filters
  Widget _filterRow(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = _filters[i];
          final on = f == _filter;
          return GestureDetector(
            onTap: () => setState(() => _filter = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: on ? AppColors.gradient : null,
                color: on ? null : context.card,
                borderRadius: BorderRadius.circular(20),
                border: on
                    ? null
                    : Border.all(color: context.muted.withValues(alpha: .25)),
              ),
              child: Text(
                f,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : null,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------- Empty Landing
  Widget _emptyLanding(BuildContext context, List<Video> trending) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        if (_recents.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent searches',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .4,
                    color: context.muted,
                  ),
                ),
              ),
              TextButton(
                onPressed: _clearRecents,
                child: const Text('Clear', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in _recents)
                InputChip(
                  avatar: Icon(
                    Icons.history_rounded,
                    size: 16,
                    color: context.muted,
                  ),
                  label: Text(r),
                  backgroundColor: context.card,
                  side: BorderSide(color: context.muted.withValues(alpha: .2)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onPressed: () => _setQuery(r),
                  onDeleted: () => _removeRecent(r),
                  deleteIcon: const Icon(Icons.close_rounded, size: 16),
                ),
            ],
          ),
          const SizedBox(height: 26),
        ],
        if (trending.isNotEmpty) ...[
          Text(
            'Trending now',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: .4,
              color: context.muted,
            ),
          ),
          const SizedBox(height: 10),
          for (final v in trending)
            _trendingCard(context, v, onTap: () => _setQuery(v.title)),
        ],
      ],
    );
  }

  Widget _trendingCard(
    BuildContext context,
    Video v, {
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    v.isShort
                        ? Icons.bolt_rounded
                        : Icons.local_fire_department_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${v.channelName}  •  ${fmtCount(v.views)} views',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: context.muted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.north_east_rounded, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}