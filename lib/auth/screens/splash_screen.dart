// ignore_for_file: unnecessary_underscores

import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import 'auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // intro animation (logo pop + text slide)
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  // soft pulse behind the logo
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  // bottom loading bar
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2800), _go);
  }

  void _go() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const AuthGate(),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    _progress.dispose();
    super.dispose();
  }

  Widget _glow(double size, Alignment a) => Align(
        alignment: a,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              AppColors.accent2.withValues(alpha: .16),
              Colors.transparent,
            ]),
          ),
        ),
      );

  Widget _logo() => Container(
        width: 124,
        height: 124,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: .22),
              blurRadius: 36,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Image.asset(
            'assets/youtube.png',
            fit: BoxFit.contain,
            // Logo load aagala na console la reason print aagum (pubspec la asset add pannala na inga theriyum)
            errorBuilder: (_, error, __) {
              debugPrint('Splash logo load fail: $error');
              return Container(
                color: AppColors.accent,
                child: const Icon(Icons.play_arrow_rounded, size: 70, color: Colors.white),
              );
            },
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final logoScale = CurvedAnimation(parent: _intro, curve: const Interval(0, .6, curve: Curves.elasticOut));
    final logoFade = CurvedAnimation(parent: _intro, curve: const Interval(0, .35, curve: Curves.easeOut));
    final textFade = CurvedAnimation(parent: _intro, curve: const Interval(.45, 1, curve: Curves.easeOut));
    final textSlide = Tween<Offset>(begin: const Offset(0, .5), end: Offset.zero).animate(textFade);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SizedBox.expand(
        child: Stack(children: [
          _glow(420, Alignment.topLeft),
          _glow(360, Alignment.bottomRight),
          Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // logo + soft pulsing rings
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, child) {
                  final p = Curves.easeInOut.transform(_pulse.value);
                  return Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 190 + 36 * p,
                      height: 190 + 36 * p,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent2.withValues(alpha: .06 + .05 * (1 - p)),
                      ),
                    ),
                    Container(
                      width: 156 + 18 * p,
                      height: 156 + 18 * p,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accent.withValues(alpha: .12 + .14 * (1 - p)), width: 1.5),
                      ),
                    ),
                    child!,
                  ]);
                },
                child: ScaleTransition(
                  scale: logoScale,
                  child: FadeTransition(opacity: logoFade, child: _logo()),
                ),
              ),
              const SizedBox(height: 34),
              SlideTransition(
                position: textSlide,
                child: FadeTransition(
                  opacity: textFade,
                  child: Column(children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1),
                        children: [
                          TextSpan(text: 'Mini', style: TextStyle(color: Color(0xFF14262A))),
                          TextSpan(text: 'Tube', style: TextStyle(color: AppColors.accent)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'WATCH  •  SHARE  •  CREATE',
                      style: TextStyle(color: Colors.black45, fontSize: 12.5, letterSpacing: 2.4, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
          // loading bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 64,
            child: Center(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 150,
                    height: 4,
                    child: LinearProgressIndicator(
                      value: Curves.easeInOut.transform(_progress.value),
                      color: AppColors.accent,
                      backgroundColor: Colors.black12,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}