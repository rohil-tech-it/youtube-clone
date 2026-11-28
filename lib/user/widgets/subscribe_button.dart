import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../services/subscription_service.dart';

/// Subscribe / Subscribed pill.
/// - Hidden on your own channel.
/// - Tapping "Subscribed" asks for confirmation before unsubscribing.
class SubscribeButton extends StatefulWidget {
  final String channelId, name, avatar;
  final bool onDark;
  const SubscribeButton({
    super.key,
    required this.channelId,
    required this.name,
    required this.avatar,
    this.onDark = false,
  });

  @override
  State<SubscribeButton> createState() => _SubscribeButtonState();
}

class _SubscribeButtonState extends State<SubscribeButton> {
  late final Stream<bool> _subscribed = SubscriptionService.isSubscribed(widget.channelId);
  bool _busy = false;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  Future<void> _onTap(bool subscribed) async {
    if (_busy) return;

    if (subscribed) {
      final channel = widget.name.isEmpty ? 'this channel' : widget.name;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Unsubscribe from $channel?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Unsubscribe', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    try {
      final nowSubscribed = await SubscriptionService.toggle(
        channelId: widget.channelId,
        name: widget.name,
        avatar: widget.avatar,
      );
      _snack(nowSubscribed ? 'Subscribed' : 'Unsubscribed');
    } catch (e) {
      _snack('Could not update subscription. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null || me == widget.channelId) return const SizedBox.shrink();

    return StreamBuilder<bool>(
      stream: _subscribed,
      builder: (context, snap) {
        final on = snap.data ?? false;
        return Opacity(
          opacity: _busy ? 0.6 : 1,
          child: GestureDetector(
            onTap: () => _onTap(on),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: on ? null : AppColors.gradient,
                color: on ? (widget.onDark ? Colors.white24 : Colors.grey.withValues(alpha: .25)) : null,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (on)
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: Icon(Icons.notifications_active, size: 15, color: widget.onDark ? Colors.white : null),
                  ),
                Text(
                  on ? 'Subscribed' : 'Subscribe',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: (on && !widget.onDark) ? null : Colors.white,
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
