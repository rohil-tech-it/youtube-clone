import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/theme_controller.dart';

Color studioLine(BuildContext c) => c.muted.withValues(alpha: .22);

class StudioPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const StudioPanel({super.key, required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: studioLine(context)),
        ),
        child: child,
      );
}

class StudioHeading extends StatelessWidget {
  final String title;
  final String? subtitle;
  const StudioHeading(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.5)),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: TextStyle(fontSize: 13, color: context.muted)),
        ],
      ]);
}

class StudioTabs extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  const StudioTabs({super.key, required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: studioLine(context)))),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final o in options)
              InkWell(
                onTap: () => onSelected(o),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: o == selected ? AppColors.accent : Colors.transparent, width: 2.5),
                    ),
                  ),
                  child: Text(
                    o,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: o == selected ? null : context.muted,
                    ),
                  ),
                ),
              ),
          ]),
        ),
      );
}

class StudioSearchField extends StatelessWidget {
  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  const StudioSearchField({super.key, required this.hint, this.controller, this.onChanged, this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: c));
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: context.card,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: b(studioLine(context)),
        enabledBorder: b(studioLine(context)),
        focusedBorder: b(AppColors.accent),
      ),
    );
  }
}

class VisibilityCell extends StatelessWidget {
  final String value;
  const VisibilityCell(this.value, {super.key});

  @override
  Widget build(BuildContext context) {
     final (icon, color) = switch (value) {
      'Public' => (Icons.public_rounded, Colors.green),
      'Unlisted' => (Icons.link_rounded, Colors.orange),
      'Pending' => (Icons.hourglass_top_rounded, Colors.amber),
      _ => (Icons.lock_outline_rounded, Colors.redAccent),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 8),
      Text(value, style: const TextStyle(fontSize: 13)),
    ]);
  }
}

class StudioHeadCell extends StatelessWidget {
  final String text;
  final TextAlign align;
  const StudioHeadCell(this.text, {super.key, this.align = TextAlign.left});

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: align,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.muted, letterSpacing: .3),
      );
}

class ThemeMenuButton extends StatelessWidget {
  const ThemeMenuButton({super.key});

  PopupMenuItem<ThemeMode> _item(ThemeMode m, IconData icon, String label, ThemeMode current) {
    final on = m == current;
    return PopupMenuItem<ThemeMode>(
      value: m,
      child: Row(children: [
        Icon(icon, size: 20, color: on ? AppColors.accent : null),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: TextStyle(fontWeight: on ? FontWeight.w800 : FontWeight.w500))),
        if (on) const Icon(Icons.check_rounded, size: 18, color: AppColors.accent),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final t = ThemeController.instance;
        return PopupMenuButton<ThemeMode>(
          tooltip: 'Appearance',
          offset: const Offset(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          icon: Icon(t.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
          onSelected: t.setMode,
          itemBuilder: (_) => [
            _item(ThemeMode.system, Icons.brightness_auto_rounded, 'Use device theme', t.mode),
            _item(ThemeMode.dark, Icons.dark_mode_rounded, 'Dark theme', t.mode),
            _item(ThemeMode.light, Icons.light_mode_rounded, 'Light theme', t.mode),
          ],
        );
      },
    );
  }
}