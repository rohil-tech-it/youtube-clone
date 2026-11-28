import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Divider with the word "or" in the middle.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Divider(height: 1, color: context.muted.withValues(alpha: 0.25)),
    );
    return Row(children: [
      line,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text('or',
            style: TextStyle(
                color: context.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
      ),
      line,
    ]);
  }
}

class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool loading;
  final String label;

  const GoogleSignInButton({
    super.key,
    required this.onTap,
    this.loading = false,
    this.label = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final bg = dark ? const Color(0xFF131314) : Colors.white;
    final fg = dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);
    final border = dark ? const Color(0xFF8E918F) : const Color(0xFF747775);

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: loading ? null : onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            else
              const SizedBox(
                width: 22,
                height: 22,
                child: CustomPaint(painter: _GoogleLogoPainter()),
              ),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.22;
    final rect = Rect.fromCircle(
      center: Offset(s / 2, s / 2),
      radius: (s - stroke) / 2,
    );
    double rad(double d) => d * math.pi / 180;

    Paint ring(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    const red = Color(0xFFEA4335);
    const yellow = Color(0xFFFBBC05);
    const green = Color(0xFF34A853);
    const blue = Color(0xFF4285F4);

    // Angles are clockwise from 3 o'clock. Sweeps overlap slightly to hide seams.
    canvas.drawArc(rect, rad(-140), rad(96.5), false, ring(red));
    canvas.drawArc(rect, rad(129), rad(91.5), false, ring(yellow));
    canvas.drawArc(rect, rad(44), rad(86.5), false, ring(green));
    canvas.drawArc(rect, rad(-1), rad(46.5), false, ring(blue));

    // Horizontal bar of the "G"
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2, stroke),
      Paint()..color = blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}