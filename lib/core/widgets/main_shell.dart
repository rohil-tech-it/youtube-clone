import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../user/screens/home_screen.dart';
import '../../user/screens/library_screen.dart';
import '../../user/screens/profile_screen.dart';
import '../../user/screens/search_screen.dart';
import '../../user/screens/shorts_screen.dart';
import '../../user/screens/subscriptions_screen.dart';
import '../../user/screens/upload_screen.dart';
import '../../user/widgets/account_menu.dart';
import '../../user/widgets/voice_search_button.dart';
import '../app_theme.dart';
import '../responsive.dart';
import 'app_bottom_bar.dart';

class _Section {
  final IconData icon, activeIcon;
  final String label;
  const _Section(this.icon, this.activeIcon, this.label);
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // 0-3 are the mobile tabs. 4-7 only exist in the web sidebar.
  static const _sections = <_Section>[
    _Section(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _Section(Icons.play_circle_outline, Icons.play_circle_rounded, 'Shorts'),
    _Section(Icons.subscriptions_outlined, Icons.subscriptions_rounded,
        'Subscriptions'),
    _Section(Icons.account_circle_outlined, Icons.account_circle, 'You'),
    _Section(Icons.history, Icons.history, 'History'),
    _Section(Icons.thumb_up_outlined, Icons.thumb_up, 'Liked videos'),
    _Section(Icons.watch_later_outlined, Icons.watch_later, 'Watch later'),
    _Section(Icons.video_library_outlined, Icons.video_library, 'Your videos'),
  ];

  final _navKeys =
      List.generate(_sections.length, (_) => GlobalKey<NavigatorState>());
  final Set<int> _built = {0}; // tabs are created the first time they are opened
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  bool _sidebarOpen = true;

  int get _index => ShellNav.tab.value;

  @override
  void initState() {
    super.initState();
    ShellNav.tab.value = 0;
    ShellNav.tab.addListener(_onTab);
    _searchFocus.addListener(() {
      if (mounted) setState(() {}); // focus border colour
    });
  }

  @override
  void dispose() {
    ShellNav.tab.removeListener(_onTab);
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onTab() => setState(() => _built.add(_index));

  void _select(int i) {
    if (i == _index) {
      _navKeys[i].currentState?.popUntil((r) => r.isFirst); // active tab again = back to its first screen
    } else {
      ShellNav.tab.value = i;
    }
  }

  Future<void> _onBack() async {
    final nav = _navKeys[_index].currentState;
    if (nav != null && await nav.maybePop()) return;
    if (_index != 0) {
      ShellNav.tab.value = 0;
    } else {
      SystemNavigator.pop();
    }
  }

  void _create() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const UploadScreen()),
    );
  }

  void _submitSearch(String q) {
    final t = q.trim();
    if (t.isEmpty) return;
    ShellNav.tab.value = 0;
    _navKeys[0].currentState?.push(
      MaterialPageRoute(builder: (_) => SearchScreen(initialQuery: t)),
    );
    _search.clear();
  }

  // ---------- Pages ----------
  Widget _root(int i) {
    switch (i) {
      case 0:
        return const HomeScreen();
      case 1:
        return const ShortsScreen();
      case 2:
        return const SubscriptionsScreen();
      case 3:
        return const ProfileScreen();
      case 4:
        return const LibraryScreen(title: 'History', kind: 'history');
      case 5:
        return const LibraryScreen(title: 'Liked videos', kind: 'liked');
      case 6:
        return const LibraryScreen(title: 'Watch later', kind: 'saved');
      default:
        return const LibraryScreen(title: 'Your videos', kind: 'mine');
    }
  }

  Widget _page(int i, bool wide) {
    final nav = Navigator(
      key: _navKeys[i],
      onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _root(i)),
    );
    // Mobile, Home and Shorts = full width. The Shorts screen lays out its own card, buttons and arrows.
    if (!wide || i == 0 || i == 1) return nav;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: nav,
      ),
    );
  }

  Widget _body(bool wide) {
    final idx = _index;
    return IndexedStack(
      index: idx,
      children: [
        for (var i = 0; i < _sections.length; i++)
          // Shorts is only alive while it is visible, so its video stops playing
          if (i == idx || (_built.contains(i) && i != 1))
            _page(i, wide)
          else
            const SizedBox.shrink(),
      ],
    );
  }

  // ---------- Mobile ----------
  Widget _mobile() {
    final idx = _index;
    return Scaffold(
      body: _body(false),
      floatingActionButton: AppAddButton(onPressed: _create),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AppBottomBar(
        currentIndex: idx < 4 ? idx : 3,
        onTap: _select,
      ),
    );
  }

  // ---------- Web ----------
  Widget _web() {
    return Scaffold(
      body: Column(
        children: [
          _topBar(),
          Expanded(
            child: Row(
              children: [
                SizedBox(width: _sidebarOpen ? 240 : 76, child: _sidebar()),
                Expanded(child: _body(true)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.bg,
        border: Border(bottom: BorderSide(color: context.line)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => setState(() => _sidebarOpen = !_sidebarOpen),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              ShellNav.tab.value = 0;
              _navKeys[0].currentState?.popUntil((r) => r.isFirst);
            },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Row(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 8),
                const Text('MiniTube',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8)),
              ]),
            ),
          ),
          // Search bar + mic sit together in the centre (like YouTube)
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Row(
                  children: [
                    Expanded(child: _searchField()),
                    const SizedBox(width: 12),
                    VoiceSearchButton(
                      onResult: (text, done) {
                        // Live text while speaking
                        _search.value = TextEditingValue(
                          text: text,
                          selection:
                              TextSelection.collapsed(offset: text.length),
                        );
                        // Search when speech is finished
                        if (done && text.trim().isNotEmpty) {
                          _submitSearch(text);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          _createButton(),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {},
          ),
          const SizedBox(width: 4),
          const AccountMenuButton(),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  /// YouTube-style search: rounded input + grey search button on the right.
  Widget _searchField() {
    final focused = _searchFocus.hasFocus;
    final borderColor = focused ? AppColors.accent : context.line;
    final fill = context.isDark ? AppColors.surfaceDark : Colors.white;
    final btnFill = context.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.grey.shade100;

    return Container(
      height: 42,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: borderColor, width: focused ? 1.5 : 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 18, right: 8),
              child: Center(
                child: TextField(
                  controller: _search,
                  focusNode: _searchFocus,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _submitSearch,
                  style: const TextStyle(fontSize: 15),
                  decoration:
                      const InputDecoration.collapsed(hintText: 'Search'),
                ),
              ),
            ),
          ),
          Material(
            color: btnFill,
            child: InkWell(
              onTap: () => _submitSearch(_search.text),
              child: Container(
                width: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: borderColor)),
                ),
                child: const Icon(Icons.search_rounded, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _createButton() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _create,
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                gradient: AppColors.gradient,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, color: Colors.white, size: 20),
                SizedBox(width: 6),
                Text('Create',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
              ]),
            ),
          ),
        ),
      );

  Widget _sidebar() {
    final idx = _index;
    if (!_sidebarOpen) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        children: [for (final i in [0, 1, 2, 3]) _miniItem(i, idx)],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        _fullItem(0, idx),
        _fullItem(1, idx),
        _fullItem(2, idx),
        Divider(height: 24, color: context.line),
        _fullItem(3, idx), // "You" heading
        for (final i in [4, 5, 6, 7]) _fullItem(i, idx),
      ],
    );
  }

  Widget _fullItem(int i, int idx) {
    final s = _sections[i];
    final sel = i == idx;
    final color = sel ? AppColors.accent : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: sel ? AppColors.accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: context.hover,
          onTap: () => _select(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(children: [
              Icon(sel ? s.activeIcon : s.icon, size: 22, color: color),
              const SizedBox(width: 20),
              Expanded(
                child: Text(s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: color)),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _miniItem(int i, int idx) {
    final s = _sections[i];
    final sel = i == idx;
    final color = sel ? AppColors.accent : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: sel ? AppColors.accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          hoverColor: context.hover,
          onTap: () => _select(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Icon(sel ? s.activeIcon : s.icon, size: 22, color: color),
              const SizedBox(height: 6),
              Text(s.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: color)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = Responsive.isWide(context);
    return ScrollConfiguration(
      // Mouse drag scrolling (Shorts, chips, shelves) is off by default on web
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _onBack();
        },
        child: wide ? _web() : _mobile(),
      ),
    );
  }
}