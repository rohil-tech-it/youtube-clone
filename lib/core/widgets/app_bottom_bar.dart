import 'package:flutter/material.dart';
import '../app_theme.dart';

/// Bottom bar with a docked center "create" button.
/// Layout: [Home] [Shorts] [ + ] [Subscriptions] [You]
class AppBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = <_NavItem>[
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItem(Icons.play_circle_outline, Icons.play_circle_rounded, 'Shorts'),
    _NavItem(Icons.subscriptions_outlined, Icons.subscriptions_rounded,
        'Subscriptions'),
    _NavItem(Icons.person_outline, Icons.person_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    return BottomAppBar(
      color: context.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black,
      elevation: 10,
      height: 66,
      padding: EdgeInsets.zero,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        children: [
          _tab(context, 0),
          _tab(context, 1),
          const SizedBox(width: 76), // space for the center button
          _tab(context, 2),
          _tab(context, 3),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, int index) {
    final item = _items[index];
    final selected = index == currentIndex;
    final color = selected ? AppColors.accent : context.muted;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 50,
              height: 28,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.accent.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

/// Center docked "+" button (teal gradient).
class AppAddButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AppAddButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.gradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.4),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
        ),
      ),
    );
  }
}