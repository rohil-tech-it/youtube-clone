import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../screens/home_screen.dart';
import '../screens/shorts_screen.dart';
import '../screens/subscriptions_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/upload_screen.dart';
import 'my_avatar.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;

  /// [dark] = the bar is navy (dark mode, or on the Shorts tab).
  Widget _item(
    int i,
    IconData icon,
    IconData activeIcon,
    String label, {
    required bool dark,
    Widget? custom, // e.g. the profile photo for "You"
  }) {
    final active = index == i;

    // Navy is the main color on white; on the navy bar it switches to purple
    final on = dark ? AppColors.purpleSoft : AppColors.navy;
    final off = dark ? AppColors.slate400 : AppColors.slate500;
    final pill = dark
        ? AppColors.purple.withValues(alpha: .22)
        : AppColors.navyTint;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => index = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(horizontal: active ? 14 : 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? pill : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(children: [
          custom ??
              Icon(active ? activeIcon : icon, size: 24, color: active ? on : off),
          if (active) ...[
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(color: on, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Shorts tab always uses the dark (navy) bar because the video is black
    final darkBar = index == 1 || context.isDark;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: index, children: [
        const HomeScreen(),
        ShortsScreen(active: index == 1),
        const SubscriptionsScreen(),
        const ProfileScreen(),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 66,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: darkBar ? AppColors.navy : AppColors.white,
            borderRadius: BorderRadius.circular(34),
            border: darkBar ? Border.all(color: AppColors.navy3) : null,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: darkBar ? .45 : .12),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _item(0, Icons.home_outlined, Icons.home_rounded, 'Home', dark: darkBar),
            _item(1, Icons.bolt_outlined, Icons.bolt_rounded, 'Shorts', dark: darkBar),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UploadScreen()),
              ),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: AppColors.gradient, // navy -> purple
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.purple.withValues(alpha: .35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
              ),
            ),
            _item(2, Icons.subscriptions_outlined, Icons.subscriptions_rounded, 'Subs',
                dark: darkBar),
            // "You" shows the profile photo, like YouTube
            _item(3, Icons.person_outline, Icons.person_rounded, 'You',
                dark: darkBar,
                custom: Container(
                  padding: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: index == 3
                          ? (darkBar ? AppColors.purpleSoft : AppColors.navy)
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                  child: const MyAvatar(size: 24),
                )),
          ]),
        ),
      ),
    );
  }
}