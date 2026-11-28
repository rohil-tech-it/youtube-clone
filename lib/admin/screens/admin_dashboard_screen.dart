// ignore_for_file: unused_import, duplicate_import

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../auth/services/auth_service.dart';
import '../../core/theme_controller.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../services/admin_service.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/studio_widgets.dart';
import 'admin_comments_screen.dart';
import 'admin_overview_screen.dart';
import 'admin_users_screen.dart';
import 'admin_videos_screen.dart';
import '../../core/theme_controller.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final Stream<bool> _admin = AdminService.isAdmin();
  final ValueNotifier<String> _search = ValueNotifier('');
  final _searchCtrl = TextEditingController();
  int _i = 0;

  static const _tabs = <(IconData, IconData, String)>[
    (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard'),
    (Icons.video_library_outlined, Icons.video_library_rounded, 'Content'),
    (Icons.people_outline_rounded, Icons.people_rounded, 'Users'),
    (Icons.forum_outlined, Icons.forum_rounded, 'Comments'),
  ];

  void _go(int i) => setState(() => _i = i);

  void _submitSearch(String v) {
    _search.value = v.trim();
    _go(1);
  }

  @override
  void dispose() {
    _search.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    if (await confirmDialog(
      context,
      'Sign out?',
      'You will be logged out of the admin panel.',
      action: 'Sign out',
    )) {
      await AuthService.signOut();
    }
  }

  Widget _sidebar(bool extended) {
    return Container(
      width: extended ? 240 : 76,
      decoration: BoxDecoration(
        color: context.card,
        border: Border(right: BorderSide(color: studioLine(context))),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        children: [
          if (extended) ...[
            Center(child: AvatarRing(url: AuthService.avatar, size: 96)),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Your channel',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text(
                AuthService.name,
                style: TextStyle(fontSize: 12.5, color: context.muted),
              ),
            ),
            const SizedBox(height: 18),
          ] else ...[
            Center(child: AvatarRing(url: AuthService.avatar, size: 40)),
            const SizedBox(height: 16),
          ],
          for (var k = 0; k < _tabs.length; k++)
            _NavItem(
              icon: _tabs[k].$1,
              activeIcon: _tabs[k].$2,
              label: _tabs[k].$3,
              selected: _i == k,
              extended: extended,
              onTap: () => _go(k),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _admin,
      builder: (context, snap) {
        if (!snap.hasData) return const Scaffold(body: LoadingView());
        if (snap.data != true) {
          return Scaffold(
            appBar: AppBar(
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: AuthService.signOut,
                ),
              ],
            ),
            body: const EmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Access denied',
              subtitle: 'This panel is restricted to administrators only',
            ),
          );
        }

        final pages = [
          AdminOverviewScreen(onNavigate: _go),
          AdminVideosScreen(externalQuery: _search),
          const AdminUsersScreen(),
          const AdminCommentsScreen(),
        ];
        final body = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: IndexedStack(index: _i, children: pages),
          ),
        );

        return LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 800;
            final extended = c.maxWidth >= 1100;
            return Scaffold(
              appBar: AppBar(
                automaticallyImplyLeading: false,
                toolbarHeight: 64,
                elevation: 0,
                scrolledUnderElevation: 0,
                backgroundColor: context.card,
                shape: Border(bottom: BorderSide(color: studioLine(context))),
                titleSpacing: 16,
                title: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: AppColors.gradient,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'MiniTube',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Studio',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: context.muted,
                      ),
                    ),
                    if (c.maxWidth >= 760)
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: StudioSearchField(
                              hint: 'Search across your channel',
                              controller: _searchCtrl,
                              onSubmitted: _submitSearch,
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                  ],
                ),
                actions: [
                  const ThemeMenuButton(),
                  PopupMenuButton<String>(
                    tooltip: 'Account',
                    offset: const Offset(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    onSelected: (v) {
                      if (v == 'out') _signOut();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        enabled: false,
                        child: Text(
                          AuthService.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'out',
                        child: Text('Sign out'),
                      ),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: AvatarRing(url: AuthService.avatar, size: 34),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              body: wide
                  ? Row(
                      children: [
                        _sidebar(extended),
                        Expanded(child: body),
                      ],
                    )
                  : body,
              bottomNavigationBar: wide
                  ? null
                  : NavigationBar(
                      selectedIndex: _i,
                      onDestinationSelected: _go,
                      backgroundColor: context.card,
                      indicatorColor: AppColors.accent.withValues(alpha: .15),
                      destinations: [
                        for (final t in _tabs)
                          NavigationDestination(
                            icon: Icon(t.$1),
                            selectedIcon: Icon(t.$2, color: AppColors.accent),
                            label: t.$3,
                          ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon, activeIcon;
  final String label;
  final bool selected, extended;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : context.muted;
    final item = Container(
      height: 48,
      margin: const EdgeInsets.only(bottom: 4),
      padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 0),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.accent.withValues(alpha: .10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: extended
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          Icon(selected ? activeIcon : icon, color: color, size: 22),
          if (extended) ...[
            const SizedBox(width: 18),
            Text(
              label,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                fontSize: 14,
                color: selected ? AppColors.accent : null,
              ),
            ),
          ],
        ],
      ),
    );
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: extended ? item : Tooltip(message: label, child: item),
    );
  }
}
