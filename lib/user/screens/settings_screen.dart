// ignore_for_file: curly_braces_in_flow_control_structures, deprecated_member_use

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../auth/screens/login_screen.dart';
import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';
import '../../core/prefs_service.dart';
import '../../core/settings_service.dart';
import '../../core/theme_controller.dart';
import '../services/download_service.dart';
import 'downloads_screen.dart';

enum _Sec {
  account('Account', Icons.person_outline_rounded),
  time('Time management', Icons.schedule_rounded),
  notifications('Notifications', Icons.notifications_none_rounded),
  playback('Playback and performance', Icons.play_circle_outline_rounded),
  downloads('Downloads', Icons.download_rounded),
  privacy('Privacy', Icons.lock_outline_rounded),
  connected('Connected apps', Icons.apps_rounded),
  billing('Billing and payments', Icons.payments_outlined),
  advanced('Advanced settings', Icons.tune_rounded);

  final String title;
  final IconData icon;
  const _Sec(this.title, this.icon);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  _Sec _sel = _Sec.account;

  @override
  void initState() {
    super.initState();
    PrefsService.instance.load();
    SettingsService.instance.load();
    DownloadService.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 840;
          if (wide) {
            return Row(
              children: [
                SizedBox(
                  width: 270,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final s in _Sec.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: ListTile(
                            selected: _sel == s,
                            selectedTileColor: AppColors.accent.withValues(
                              alpha: 0.12,
                            ),
                            selectedColor: AppColors.accent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            leading: Icon(s.icon),
                            title: Text(
                              s.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            onTap: () => setState(() => _sel = s),
                          ),
                        ),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: context.muted.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: _SectionContent(
                          key: ValueKey(_sel),
                          sec: _sel,
                          showTitle: true,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _Sec.values.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 62),
                      ListTile(
                        leading: Icon(
                          _Sec.values[i].icon,
                          color: AppColors.accent,
                        ),
                        title: Text(
                          _Sec.values[i].title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => _SectionPage(sec: _Sec.values[i]),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionPage extends StatelessWidget {
  final _Sec sec;
  const _SectionPage({required this.sec});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          sec.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        child: _SectionContent(sec: sec),
      ),
    );
  }
}

// ======================= Section content =======================

class _SectionContent extends StatefulWidget {
  final _Sec sec;
  final bool showTitle;
  const _SectionContent({super.key, required this.sec, this.showTitle = false});
  @override
  State<_SectionContent> createState() => _SectionContentState();
}

class _SectionContentState extends State<_SectionContent> {
  final p = PrefsService.instance;
  final s = SettingsService.instance;
  final dl = DownloadService.instance;
  final _auth = FirebaseAuth.instance;

  // ---------- helpers ----------
  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(m), behavior: SnackBarBehavior.floating),
      );
  }

  Future<bool> _confirm(
    String title,
    String msg,
    String action, {
    bool danger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              action,
              style: TextStyle(color: danger ? Colors.red : AppColors.accent),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<T?> _choose<T>(
    String title,
    List<T> options,
    T current,
    String Function(T) label,
  ) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final o in options)
            ListTile(
              title: Text(label(o)),
              trailing: o == current
                  ? const Icon(Icons.check_rounded, color: AppColors.accent)
                  : null,
              onTap: () => Navigator.pop(ctx, o),
            ),
        ],
      ),
    );
  }

  Widget _head(String t) => Padding(
    padding: const EdgeInsets.only(left: 6, top: 6, bottom: 10),
    child: Text(
      t.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: context.muted,
      ),
    ),
  );

  Widget _card(List<Widget> rows) {
    final kids = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (i > 0) kids.add(const Divider(height: 1, indent: 16));
      kids.add(rows[i]);
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 22),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: kids),
    );
  }

  Widget _switch(String title, String sub, bool v, ValueChanged<bool> f) =>
      SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        activeTrackColor: AppColors.accent,
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Text(
          sub,
          style: TextStyle(color: context.muted, fontSize: 12.5),
        ),
        value: v,
        onChanged: f,
      );

  Widget _nav(
    String title,
    String? sub,
    VoidCallback? onTap, {
    bool danger = false,
    IconData? icon,
    Widget? trailing,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    leading: icon == null
        ? null
        : Icon(icon, color: danger ? Colors.red : AppColors.accent),
    title: Text(
      title,
      style: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 15,
        color: danger ? Colors.red : null,
      ),
    ),
    subtitle: sub == null
        ? null
        : Text(sub, style: TextStyle(color: context.muted, fontSize: 12.5)),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : const Icon(Icons.chevron_right_rounded, color: Colors.grey)),
    onTap: onTap,
  );

  // ---------- actions ----------
  Future<void> _editName(String current) async {
    final c = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Your name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final name = c.text.trim();
    if (ok != true || name.isEmpty || name == current) return;
    try {
      final u = _auth.currentUser!;
      await u.updateDisplayName(name);
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        'name': name,
      }, SetOptions(merge: true));
      await u.reload();
      if (mounted) setState(() {});
      _snack('Name updated');
    } catch (e) {
      _snack('Could not update name: $e');
    }
  }

  Future<void> _changePassword() async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      _snack('This account has no email address');
      return;
    }
    if (!await _confirm(
      'Change password',
      'We will send a password reset link to $email.',
      'Send link',
    )) {
      return;
    }
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _snack('Reset link sent to $email');
    } catch (e) {
      _snack('Could not send link: $e');
    }
  }

  void _goLogin() {
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (r) => false,
    );
  }

  Future<void> _logout() async {
    if (!await _confirm(
      'Log out?',
      'You will need to sign in again.',
      'Log out',
      danger: true,
    ))
      return;
    await AuthService.signOut();
    if (mounted) _goLogin();
  }

  Future<void> _clearHistory() async {
    if (!await _confirm(
      'Clear watch history',
      'All videos will be removed from your watch history.',
      'Clear',
      danger: true,
    )) {
      return;
    }
    try {
      final uid = _auth.currentUser!.uid;
      final db = FirebaseFirestore.instance;
      final snap = await db
          .collection('users')
          .doc(uid)
          .collection('history')
          .get();
      if (snap.docs.isEmpty) {
        _snack('Your history is already empty');
        return;
      }
      var batch = db.batch();
      var n = 0;
      for (final d in snap.docs) {
        batch.delete(d.reference);
        if (++n % 400 == 0) {
          await batch.commit();
          batch = db.batch();
        }
      }
      await batch.commit();
      _snack('Watch history cleared');
    } catch (e) {
      _snack('Could not clear history: $e');
    }
  }

  Future<void> _deleteAccount() async {
    if (!await _confirm(
      'Delete account?',
      'This permanently deletes your account and cannot be undone.',
      'Delete',
      danger: true,
    )) {
      return;
    }
    try {
      final u = _auth.currentUser!;
      await FirebaseFirestore.instance.collection('users').doc(u.uid).delete();
      await u.delete();
      if (mounted) _goLogin();
    } on FirebaseAuthException catch (e) {
      _snack(
        e.code == 'requires-recent-login'
            ? 'Please log out, sign in again and retry'
            : 'Could not delete account: ${e.message}',
      );
    } catch (e) {
      _snack('Could not delete account: $e');
    }
  }

  Future<void> _pickTime() async {
    final parts = p.get<String>('bedtime').split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 22,
        minute: int.tryParse(parts[1]) ?? 0,
      ),
    );
    if (t != null) {
      p.set(
        'bedtime',
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  // ---------- sections ----------
  List<Widget> _account() {
    final u = _auth.currentUser;
    final email = u?.email ?? '';
    final name = (u?.displayName?.trim().isNotEmpty == true)
        ? u!.displayName!.trim()
        : (email.isNotEmpty ? email.split('@').first : 'User');
    return [
      _card([
        ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.accent.withValues(alpha: 0.15),
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
          ),
          title: Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
          subtitle: Text(email, style: TextStyle(color: context.muted)),
        ),
      ]),
      _head('Profile'),
      _card([
        _nav(
          'Edit name',
          name,
          () => _editName(name),
          icon: Icons.edit_rounded,
        ),
        _nav(
          'Change password',
          'Get a reset link by email',
          _changePassword,
          icon: Icons.lock_reset_rounded,
        ),
      ]),
      _head('Appearance'),
      _card([_themeRow()]),
      _head('Session'),
      _card([
        _nav(
          'Log out',
          'Sign out of this device',
          _logout,
          icon: Icons.logout_rounded,
          danger: true,
        ),
      ]),
    ];
  }

  Widget _themeRow() => ListenableBuilder(
    listenable: ThemeController.instance,
    builder: (context, _) {
      final t = ThemeController.instance;
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            for (final e in {
              ThemeMode.system: ('Device', Icons.brightness_auto_rounded),
              ThemeMode.light: ('Light', Icons.light_mode_rounded),
              ThemeMode.dark: ('Dark', Icons.dark_mode_rounded),
            }.entries)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => t.setMode(e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        gradient: t.mode == e.key ? AppColors.gradient : null,
                        borderRadius: BorderRadius.circular(16),
                        border: t.mode == e.key
                            ? null
                            : Border.all(
                                color: context.muted.withValues(alpha: 0.25),
                              ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            e.value.$2,
                            color: t.mode == e.key
                                ? Colors.white
                                : context.muted,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            e.value.$1,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: t.mode == e.key ? Colors.white : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  List<Widget> _time() => [
    _head('Take a break'),
    _card([
      _switch(
        'Remind me to take a break',
        'Get a gentle reminder while watching',
        p.get<bool>('breakReminder'),
        (v) => p.set('breakReminder', v),
      ),
      _nav('Remind me every', '${p.get<int>('breakEvery')} minutes', () async {
        final r = await _choose<int>(
          'Remind me every',
          [15, 30, 60, 90],
          p.get<int>('breakEvery'),
          (v) => '$v minutes',
        );
        if (r != null) p.set('breakEvery', r);
      }),
    ]),
    _head('Bedtime'),
    _card([
      _switch(
        'Bedtime reminder',
        'Remind me when it is time to sleep',
        p.get<bool>('bedtimeReminder'),
        (v) => p.set('bedtimeReminder', v),
      ),
      _nav('Bedtime', p.get<String>('bedtime'), _pickTime),
    ]),
  ];

  List<Widget> _notifications() => [
    _head('Push'),
    _card([
      _switch(
        'Push notifications',
        'Allow MiniTube to notify you',
        s.pushNotifications,
        s.setPush,
      ),
      _switch(
        'Comments & replies',
        'When someone comments on your video',
        s.commentAlerts,
        s.setCommentAlerts,
      ),
      _switch(
        'New uploads',
        'From channels you subscribe to',
        s.subscriptionAlerts,
        s.setSubscriptionAlerts,
      ),
    ]),
    _head('Email'),
    _card([
      _switch(
        'Email notifications',
        'Account activity and updates',
        p.get<bool>('emailNotifications'),
        (v) => p.set('emailNotifications', v),
      ),
    ]),
  ];

  List<Widget> _playback() => [
    _head('Playback'),
    _card([
      _switch(
        'Autoplay',
        'Play the next video automatically',
        s.autoplay,
        s.setAutoplay,
      ),
      _switch(
        'Always show captions',
        'Show captions when available',
        p.get<bool>('captions'),
        (v) => p.set('captions', v),
      ),
      _switch(
        'Loop videos',
        'Replay a video when it ends',
        p.get<bool>('loopVideos'),
        (v) => p.set('loopVideos', v),
      ),
      _nav('Default playback speed', p.get<String>('playbackSpeed'), () async {
        final r = await _choose<String>(
          'Playback speed',
          ['0.5x', '0.75x', '1x', '1.25x', '1.5x', '2x'],
          p.get<String>('playbackSpeed'),
          (v) => v,
        );
        if (r != null) p.set('playbackSpeed', r);
      }),
    ]),
    _head('Performance'),
    _card([
      _switch(
        'Data saver',
        'Use less mobile data when streaming',
        s.dataSaver,
        s.setDataSaver,
      ),
      _nav('Default quality', s.quality, () async {
        final r = await _choose<String>(
          'Default video quality',
          SettingsService.qualityOptions,
          s.quality,
          (v) => v,
        );
        if (r != null) s.setQuality(r);
      }),
    ]),
  ];

  List<Widget> _downloads() => [
    _head('Download quality'),
    _card([
      for (final q in ['Ask each time', 'Standard (480p)', 'Low (144p)'])
        RadioListTile<String>(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          activeColor: AppColors.accent,
          title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
          value: q,
          groupValue: p.get<String>('downloadQuality'),
          onChanged: (v) => p.set('downloadQuality', v),
        ),
    ]),
    _head('Storage'),
    _card([
      _nav(
        'Your downloads',
        '${dl.items.length} videos  •  ${fmtBytes(dl.totalBytes)}',
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DownloadsScreen()),
          );
        },
        icon: Icons.download_done_rounded,
      ),
      _nav(
        'Delete all downloads',
        'Deleting downloads will free space on this device',
        () async {
          if (dl.items.isEmpty) {
            _snack('No downloads to delete');
            return;
          }
          if (await _confirm(
            'Delete all downloads?',
            'This will free up space on this device.',
            'Delete',
            danger: true,
          )) {
            await dl.deleteAll();
            _snack('All downloads deleted');
          }
        },
        icon: Icons.delete_outline_rounded,
        danger: true,
      ),
    ]),
  ];

  List<Widget> _privacy() => [
    _head('History'),
    _card([
      _switch(
        'Pause watch history',
        'Videos you watch will not be saved',
        p.get<bool>('pauseWatchHistory'),
        (v) => p.set('pauseWatchHistory', v),
      ),
      _switch(
        'Pause search history',
        'Your searches will not be saved',
        p.get<bool>('pauseSearchHistory'),
        (v) => p.set('pauseSearchHistory', v),
      ),
    ]),
    _head('Visibility'),
    _card([
      _switch(
        'Keep all my subscriptions private',
        'Others cannot see who you follow',
        p.get<bool>('privateSubs'),
        (v) => p.set('privateSubs', v),
      ),
      _switch(
        'Keep all my liked videos private',
        'Others cannot see what you liked',
        p.get<bool>('privateLikes'),
        (v) => p.set('privateLikes', v),
      ),
    ]),
    _head('Content'),
    _card([
      _switch(
        'Restricted mode',
        'Hide potentially mature videos',
        p.get<bool>('restrictedMode'),
        (v) => p.set('restrictedMode', v),
      ),
    ]),
  ];

  List<Widget> _connected() {
    final providers = _auth.currentUser?.providerData ?? [];
    String name(String id) => switch (id) {
      'google.com' => 'Google',
      'password' => 'Email & password',
      'apple.com' => 'Apple',
      'facebook.com' => 'Facebook',
      _ => id,
    };
    IconData icon(String id) => switch (id) {
      'google.com' => Icons.g_mobiledata_rounded,
      'password' => Icons.mail_outline_rounded,
      _ => Icons.link_rounded,
    };
    return [
      _head('Sign-in methods'),
      _card([
        if (providers.isEmpty)
          _nav('No connected accounts', null, null)
        else
          for (final pr in providers)
            _nav(
              name(pr.providerId),
              pr.email ?? '',
              null,
              icon: icon(pr.providerId),
              trailing: const Chip(
                label: Text('Connected', style: TextStyle(fontSize: 11.5)),
                visualDensity: VisualDensity.compact,
              ),
            ),
      ]),
    ];
  }

  List<Widget> _billing() => [
    _head('Membership'),
    Container(
      margin: const EdgeInsets.only(bottom: 22),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MiniTube Free',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'You are on the free plan. Premium plans with ad-free viewing and more are coming soon.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    ),
    _head('Payments'),
    _card([
      _nav(
        'Payment methods',
        'No payment methods added',
        null,
        icon: Icons.credit_card_rounded,
      ),
    ]),
  ];

  List<Widget> _advanced() => [
    _head('Data'),
    _card([
      _nav(
        'Clear watch history',
        'Remove everything you watched',
        _clearHistory,
        icon: Icons.history_rounded,
      ),
    ]),
    _head('About'),
    _card([
      _nav(
        'About MiniTube',
        'Version 1.0.0',
        () => showAboutDialog(
          context: context,
          applicationName: 'MiniTube',
          applicationVersion: '1.0.0',
          children: const [SizedBox(height: 12), Text('Watch. Share. Create.')],
        ),
        icon: Icons.info_outline_rounded,
      ),
    ]),
    _head('Danger zone'),
    _card([
      _nav(
        'Delete account',
        'Permanently delete your account and data',
        _deleteAccount,
        icon: Icons.delete_forever_rounded,
        danger: true,
      ),
    ]),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([p, s, dl]),
      builder: (context, _) {
        final body = switch (widget.sec) {
          _Sec.account => _account(),
          _Sec.time => _time(),
          _Sec.notifications => _notifications(),
          _Sec.playback => _playback(),
          _Sec.downloads => _downloads(),
          _Sec.privacy => _privacy(),
          _Sec.connected => _connected(),
          _Sec.billing => _billing(),
          _Sec.advanced => _advanced(),
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showTitle)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  widget.sec.title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ...body,
          ],
        );
      },
    );
  }
}
