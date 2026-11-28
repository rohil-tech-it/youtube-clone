// ignore_for_file: unnecessary_underscores

import 'package:flutter/material.dart';

class ThumbImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  const ThumbImage({super.key, required this.url, this.fit = BoxFit.cover});

  Widget _placeholder() => Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF2A2A36), Color(0xFF15151C)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white38, size: 46)),
      );

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _placeholder();
    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => _placeholder(),
      loadingBuilder: (c, child, p) => p == null ? child : _placeholder(),
    );
  }
}
