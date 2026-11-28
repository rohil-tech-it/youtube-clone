// ignore_for_file: duplicate_ignore, unnecessary_underscores

// ignore_for_file: unnecessary_underscores

import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../models/admin_stats.dart';

class StatCard extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const StatCard({super.key, required this.icon, required this.label, required this.value, this.color = AppColors.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 14),
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -.5)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12.5, color: context.muted)),
      ]),
    );
  }
}

class AdminCard extends StatelessWidget {
  final String title;
  final Widget child;
  const AdminCard({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: context.card, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }
}

class MiniBarChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final double height;
  const MiniBarChart({super.key, required this.values, required this.labels, this.height = 160});

  @override
  Widget build(BuildContext context) {
    final maxV = max(1, values.fold<int>(0, max));
    return SizedBox(
      height: height,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${values[i]}', style: TextStyle(fontSize: 11, color: context.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                height: (height - 46) * values[i] / maxV + 4,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  gradient: values[i] == 0 ? null : AppColors.gradient,
                  color: values[i] == 0 ? Colors.grey.withValues(alpha: .25) : null,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 6),
              Text(labels[i], style: TextStyle(fontSize: 11.5, color: context.muted)),
            ]),
          ),
      ]),
    );
  }
}

class HBarList extends StatelessWidget {
  final List<BarItem> items;
  const HBarList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text('Data illa', style: TextStyle(color: context.muted));
    final maxV = max(1, items.map((e) => e.value).reduce(max));
    return Column(children: [
      for (final it in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            SizedBox(width: 110, child: Text(it.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
            const SizedBox(width: 10),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: it.value / maxV,
                  minHeight: 10,
                  color: AppColors.accent,
                  backgroundColor: Colors.grey.withValues(alpha: .2),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text('${it.value}', style: TextStyle(fontSize: 12.5, color: context.muted, fontWeight: FontWeight.w700)),
          ]),
        ),
    ]);
  }
}

class AdminSearch extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const AdminSearch({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
      );
}

class FilterChips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  const FilterChips({super.key, required this.options, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final on = options[i] == selected;
          return GestureDetector(
            onTap: () => onSelected(options[i]),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: on ? AppColors.gradient : null,
                color: on ? null : context.card,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(options[i], style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: on ? Colors.white : null)),
            ),
          );
        },
      ),
    );
  }
}

class AdminBadge extends StatelessWidget {
  final String text;
  final Color color;
  const AdminBadge(this.text, {super.key, this.color = AppColors.accent});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
      );
}

Future<bool> confirmDialog(BuildContext context, String title, String message, {String action = 'Delete', bool danger = true}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action, style: TextStyle(color: danger ? Colors.red : AppColors.accent, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok == true;
}
