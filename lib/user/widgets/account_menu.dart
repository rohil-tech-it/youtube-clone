import 'package:flutter/material.dart';
import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';
import '../../core/theme_controller.dart';
import '../screens/help_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/studio_screen.dart';
import '../screens/upload_screen.dart';
import 'create_channel_dialog.dart';
import 'my_avatar.dart';

class AccountMenuButton extends StatelessWidget {
  final double size;
  const AccountMenuButton({super.key, this.size = 34});

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox;
    final top = box.localToGlobal(Offset(0, box.size.height)).dy + 8;
    final screenH = MediaQuery.of(context).size.height;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 120),
      transitionBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      pageBuilder: (dialogCtx, _, __) => Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.only(top: top, right: 12),
          child: Material(
            color: dialogCtx.card,
            elevation: 10,
            shadowColor: Colors.black54,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 320,
                minWidth: 280,
                maxHeight: screenH - top - 16,
              ),
              child: _AccountPanel(
                onClose: () => Navigator.of(dialogCtx).pop(),
                onPush: (page) {
                  Navigator.of(dialogCtx).pop();
                  if (context.mounted) {
                    Navigator.of(context, rootNavigator: true)
                        .push(MaterialPageRoute(builder: (_) => page));
                  }
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (ctx) => Tooltip(
        message: 'Account',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _open(ctx),
          child: Padding(
            padding: const EdgeInsets.all(4),
            // Live photo: changes immediately after a profile update
            child: MyAvatar(size: size),
          ),
        ),
      ),
    );
  }
}

class _AccountPanel extends StatefulWidget {
  final VoidCallback onClose;
  final void Function(Widget page) onPush;
  const _AccountPanel({required this.onClose, required this.onPush});
  @override
  State<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<_AccountPanel> {
  bool _appearance = false;
  ChannelInfo? _channel;
  bool _channelLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadChannel();
  }

  Future<void> _loadChannel() async {
    ChannelInfo? info;
    try {
      info = await ChannelInfo.load(AuthService.user?.uid ?? '');
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _channel = info;
      _channelLoaded = true;
    });
  }

  Future<void> _channelTap() async {
    if (!_channelLoaded) return;
    final uid = AuthService.user?.uid ?? '';

    if (_channel != null) {
      widget.onPush(const StudioScreen());
      return;
    }

    // Close the menu, then open the create dialog
    final nav = Navigator.of(context, rootNavigator: true);
    widget.onClose();
    final info = await showCreateChannelDialog(nav.context, uid);
    if (info != null && nav.mounted) {
      nav.push(MaterialPageRoute(builder: (_) => const StudioScreen()));
    }
  }

  String get _themeLabel => switch (ThemeController.instance.mode) {
        ThemeMode.dark => 'Dark theme',
        ThemeMode.light => 'Light theme',
        ThemeMode.system => 'Device theme',
      };

  Future<void> _signOut() async {
    widget.onClose();
    await AuthService.signOut();
  }

  void _shortcuts() {
    // Grab the context before the menu closes
    final ctx = Navigator.of(context, rootNavigator: true).context;
    widget.onClose();
    showDialog<void>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keyboard shortcuts'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('↑   Previous Short'),
            SizedBox(height: 8),
            Text('↓   Next Short'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _div() => Divider(height: 1, color: context.muted.withValues(alpha: .2));

  Widget _item(IconData icon, String label, VoidCallback onTap, {bool chevron = false}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(children: [
          Icon(icon, size: 22),
          const SizedBox(width: 18),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14.5))),
          if (chevron) Icon(Icons.chevron_right_rounded, color: context.muted),
        ]),
      ),
    );
  }

  Widget _main() {
    final name = AuthService.name;
    final email = AuthService.user?.email ?? '';

    return Column(
      key: const ValueKey('main'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const MyAvatar(size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: context.muted)),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _channelTap,
                  child: Text(
                      !_channelLoaded
                          ? ''
                          : _channel == null
                              ? 'Create a channel'
                              : 'View your channel',
                      style: const TextStyle(
                          color: AppColors.accent, fontSize: 13.5, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ]),
        ),
        _div(),
        _item(Icons.cloud_upload_outlined, 'Upload a video',
            () => widget.onPush(const UploadScreen())),
        _item(Icons.switch_account_outlined, 'Switch account', _signOut),
        _item(Icons.logout_rounded, 'Sign out', _signOut),
        _div(),
        _item(Icons.brightness_6_outlined, 'Appearance: $_themeLabel',
            () => setState(() => _appearance = true),
            chevron: true),
        _item(Icons.keyboard_outlined, 'Keyboard shortcuts', _shortcuts),
        _div(),
        _item(Icons.settings_outlined, 'Settings',
            () => widget.onPush(const SettingsScreen())),
        _div(),
        _item(Icons.help_outline_rounded, 'Help',
            () => widget.onPush(const HelpScreen())),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _themeOption(ThemeMode m, IconData icon, String label) {
    final on = ThemeController.instance.mode == m;
    return InkWell(
      onTap: () async {
        await ThemeController.instance.setMode(m);
        if (mounted) setState(() {});
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(children: [
          SizedBox(
            width: 22,
            // Selected theme = active -> purple tick
            child: on ? const Icon(Icons.check_rounded, size: 22, color: AppColors.accent) : null,
          ),
          const SizedBox(width: 18),
          Icon(icon, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 14.5, fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
          ),
        ]),
      ),
    );
  }

  Widget _appearancePanel() {
    return Column(
      key: const ValueKey('appearance'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _appearance = false),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              Icon(Icons.arrow_back_rounded, size: 22),
              SizedBox(width: 14),
              Text('Appearance', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
        _div(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
          child: Text('Setting applies to this browser only',
              style: TextStyle(fontSize: 12.5, color: context.muted)),
        ),
        _themeOption(ThemeMode.system, Icons.brightness_auto_rounded, 'Use device theme'),
        _themeOption(ThemeMode.dark, Icons.dark_mode_outlined, 'Dark theme'),
        _themeOption(ThemeMode.light, Icons.light_mode_outlined, 'Light theme'),
        const SizedBox(height: 6),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: _appearance ? _appearancePanel() : _main(),
      ),
    );
  }
}