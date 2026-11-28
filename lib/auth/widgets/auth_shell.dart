import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

class AuthShell extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  final bool showBack;
  const AuthShell({super.key, required this.title, required this.subtitle, required this.child, this.showBack = false});

  Widget _blob(double s) => Container(
        width: s, height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [AppColors.accent.withValues(alpha: .35), Colors.transparent]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned(top: -90, right: -70, child: _blob(260)),
        Positioned(bottom: -120, left: -90, child: _blob(280)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 58, height: 58,
                    decoration: BoxDecoration(
                      gradient: AppColors.gradient,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: AppColors.accent.withValues(alpha: .4), blurRadius: 20, offset: const Offset(0, 10))],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 38),
                  ),
                  const SizedBox(height: 24),
                  Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -.8)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: TextStyle(fontSize: 14, color: context.muted)),
                  const SizedBox(height: 28),
                  child,
                ]),
              ),
            ),
          ),
        ),
        if (showBack)
          SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded), onPressed: () => Navigator.pop(context)))),
      ]),
    );
  }
}
