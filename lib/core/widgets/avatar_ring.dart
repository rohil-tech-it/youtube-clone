import 'package:flutter/material.dart';
import '../app_theme.dart';

class AvatarRing extends StatelessWidget {
  final String url;
  final double size;
  final bool ring;
  const AvatarRing({super.key, required this.url, this.size = 40, this.ring = false});

  /// Auto-generated letter avatars (pink "AB" images) are not real photos
  static bool _isGenerated(String u) =>
      u.contains('ui-avatars.com') || u.contains('dicebear.com') || u.contains('placeholder');

  /// Pulls the name from the generated URL (?name=Abarna+B) to build initials
  static String _initials(String u) {
    String name = '';
    try {
      final q = Uri.parse(u).queryParameters;
      name = q['name'] ?? q['seed'] ?? '';
    } catch (_) {}
    final parts = name.replaceAll('+', ' ').trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (parts.isEmpty) return '';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  Widget _fallback() {
    final text = url.isEmpty ? '' : _initials(url);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.navy),
      child: text.isEmpty
          ? Icon(Icons.person_rounded, size: size * .55, color: AppColors.slate200)
          : Text(
              text,
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
                fontSize: size * .38,
                height: 1,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final realPhoto = url.isNotEmpty && !_isGenerated(url);

    final avatar = realPhoto
        ? ClipOval(
            child: Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallback(), // broken link -> navy initials
            ),
          )
        : _fallback();

    if (!ring) return avatar;
    return Container(
      padding: const EdgeInsets.all(2.5),
      // Ring = active state -> electric purple
      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.purple),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, color: context.bg),
        child: avatar,
      ),
    );
  }
}