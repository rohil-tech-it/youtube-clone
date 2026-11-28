import 'package:flutter/material.dart';

import '../../auth/services/auth_service.dart';
import '../screens/studio_screen.dart';
import 'create_channel_dialog.dart';

/// Mobile "You" tab-ku: Create / View channel
class ChannelTiles extends StatefulWidget {
  const ChannelTiles({super.key});

  @override
  State<ChannelTiles> createState() => _ChannelTilesState();
}

class _ChannelTilesState extends State<ChannelTiles> {
  bool _busy = false;
  ChannelInfo? _channel;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await ChannelInfo.load(AuthService.user?.uid ?? '');
      if (mounted) setState(() => _channel = info);
    } catch (e) {
      debugPrint('Load channel error: $e');
    }
  }

  void _push(Widget page) {
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _channelTap() async {
    final uid = AuthService.user?.uid;
    if (uid == null || _busy) return;
    _busy = true;
    try {
      // Web-la already create pannirukkalaam, so marubadi check pannum
      var info = await ChannelInfo.load(uid);
      if (!mounted) return;
      info ??= await showCreateChannelDialog(context, uid);
      if (info == null || !mounted) return;
      setState(() => _channel = info);
      _push(const StudioScreen());
    } catch (e) {
      debugPrint('Channel error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load your channel')),
        );
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.account_box_outlined),
      title: Text(_channel == null ? 'Create a channel' : 'View your channel'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: _channelTap,
    );
  }
}