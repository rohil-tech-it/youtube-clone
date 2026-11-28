// ignore_for_file: unnecessary_underscores

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../auth/screens/login_screen.dart';
import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';
import '../widgets/channel_tiles.dart';
import 'downloads_screen.dart';
import 'help_screen.dart';
import 'library_screen.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';
import 'subscriptions_screen.dart';

String _fmt(int n) {
  String t(double d) {
    final s = d.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  if (n >= 1000000) return '${t(n / 1000000)}M';
  if (n >= 1000) return '${t(n / 1000)}K';
  return '$n';
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  late final String _uid = _auth.currentUser?.uid ?? '';

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userStream =
      _uid.isEmpty
      ? Stream.empty()
      : _db.collection('users').doc(_uid).snapshots();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _videosStream =
      _uid.isEmpty
      ? Stream.empty()
      : _db
            .collection('videos')
            .where('channelId', isEqualTo: _uid)
            .snapshots();

  // ---------- Helpers ----------
  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
  }

  Future<bool> _confirm(
    String title,
    String message,
    String action, {
    bool danger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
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

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  // ---------- Actions ----------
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
      await _db.collection('users').doc(u.uid).set({
        'name': name,
      }, SetOptions(merge: true));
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
    final ok = await _confirm(
      'Change password',
      'We will send a password reset link to $email.',
      'Send link',
    );
    if (!ok) return;
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _snack('Reset link sent to $email');
    } catch (e) {
      _snack('Could not send link: $e');
    }
  }

  Future<void> _logout() async {
    final ok = await _confirm(
      'Log out?',
      'You will need to sign in again.',
      'Log out',
      danger: true,
    );
    if (!ok) return;
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'MiniTube',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: AppColors.gradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.play_arrow_rounded,
          color: Colors.white,
          size: 32,
        ),
      ),
      children: const [SizedBox(height: 12), Text('Watch. Share. Create.')],
    );
  }

  // ---------- Header ----------
  Widget _avatar(String url, String name) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    return CircleAvatar(
      radius: 42,
      backgroundColor: AppColors.accent.withValues(alpha: 0.15),
      backgroundImage: url.isEmpty ? null : NetworkImage(url),
      onBackgroundImageError: url.isEmpty ? null : (_, __) {},
      child: url.isEmpty
          ? Text(
              initial,
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            )
          : null,
    );
  }

  Widget _pill(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: context.muted, fontSize: 12)),
        ],
      ),
    ),
  );

  Widget _header({
    required double top,
    required String name,
    required String email,
    required String avatar,
    required int subscribers,
    required bool isAdmin,
  }) {
    final handle = '@${email.split('@').first}';
    return Padding(
      padding: EdgeInsets.fromLTRB(18, top + 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _avatar(avatar, name),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isAdmin) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'ADMIN',
                              style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$handle  •  ${_fmt(subscribers)} subscribers',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.muted, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _pill(Icons.edit_rounded, 'Edit name', () => _editName(name)),
                const SizedBox(width: 8),
                _pill(
                  Icons.subscriptions_rounded,
                  'Subscriptions',
                  () => _open(const SubscriptionsScreen()),
                ),
                const SizedBox(width: 8),
                _pill(Icons.lock_reset_rounded, 'Password', _changePassword),
                const SizedBox(width: 8),
                _pill(
                  Icons.settings_rounded,
                  'Settings',
                  () => _open(const SettingsScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _videosStream,
            builder: (context, snap) {
              final docs = snap.data?.docs ?? const [];
              final views = docs.fold<int>(
                0,
                (a, d) => a + ((d.data()['views'] as num?)?.toInt() ?? 0),
              );
              return Row(
                children: [
                  _statCard(_fmt(docs.length), 'Videos'),
                  const SizedBox(width: 10),
                  _statCard(_fmt(views), 'Views'),
                  const SizedBox(width: 10),
                  _statCard(_fmt(subscribers), 'Subscribers'),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------- Reusable UI ----------
  Widget _iconBox(IconData icon, {bool danger = false}) {
    final color = danger ? Colors.red : AppColors.accent;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _iconBox(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: TextStyle(color: context.muted, fontSize: 12),
            ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: Colors.grey,
      ),
    );
  }

  Widget _section(String title, List<Widget> tiles) {
    final children = <Widget>[];
    for (var i = 0; i < tiles.length; i++) {
      if (i > 0) children.add(const Divider(height: 1, indent: 70));
      children.add(tiles[i]);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: context.muted,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: context.card,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: Column(children: children),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Build ----------
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _userStream,
        builder: (context, snap) {
          final data = snap.data?.data() ?? <String, dynamic>{};
          final fb = _auth.currentUser;

          final storedName = (data['name'] as String?)?.trim() ?? '';
          final name = storedName.isNotEmpty
              ? storedName
              : (fb?.displayName?.trim().isNotEmpty == true
                    ? fb!.displayName!.trim()
                    : (fb?.email?.split('@').first ?? 'User'));
          final email = (data['email'] as String?) ?? fb?.email ?? '';
          final avatar = (data['avatar'] as String?) ?? '';
          final subscribers = (data['subscribers'] as num?)?.toInt() ?? 0;
          final isAdmin = data['role'] == 'admin';

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _header(
                    top: top,
                    name: name,
                    email: email,
                    avatar: avatar,
                    subscribers: subscribers,
                    isAdmin: isAdmin,
                  ),
                  const SizedBox(height: 18),

                  _section('Channel', [const ChannelTiles()]),

                  _section('My content', [
                    _tile(
                      icon: Icons.video_library_rounded,
                      title: 'Your videos',
                      subtitle: 'Manage your uploads',
                      onTap: () => _open(
                        const LibraryScreen(title: 'My Videos', kind: 'mine'),
                      ),
                    ),
                    _tile(
                      icon: Icons.history_rounded,
                      title: 'History',
                      subtitle: 'Recently watched',
                      onTap: () => _open(
                        const LibraryScreen(
                          title: 'Watch History',
                          kind: 'history',
                        ),
                      ),
                    ),
                    _tile(
                      icon: Icons.watch_later_rounded,
                      title: 'Watch later',
                      subtitle: 'Saved videos',
                      onTap: () => _open(
                        const LibraryScreen(
                          title: 'Watch Later',
                          kind: 'saved',
                        ),
                      ),
                    ),
                    _tile(
                      icon: Icons.playlist_play_rounded,
                      title: 'Playlists',
                      subtitle: 'Your playlists',
                      onTap: () => _open(const PlaylistsScreen()),
                    ),
                    _tile(
                      icon: Icons.thumb_up_alt_rounded,
                      title: 'Liked videos',
                      subtitle: 'Videos you liked',
                      onTap: () => _open(
                        const LibraryScreen(
                          title: 'Liked Videos',
                          kind: 'liked',
                        ),
                      ),
                    ),
                    _tile(
                      icon: Icons.download_rounded,
                      title: 'Downloads',
                      subtitle: 'Watch offline',
                      onTap: () => _open(const DownloadsScreen()),
                    ),
                    _tile(
                      icon: Icons.subscriptions_rounded,
                      title: 'Subscriptions',
                      subtitle: 'Channels you follow',
                      onTap: () => _open(const SubscriptionsScreen()),
                    ),
                  ]),

                  _section('Settings', [
                    _tile(
                      icon: Icons.settings_rounded,
                      title: 'Settings',
                      subtitle:
                          'Account, notifications, playback, privacy and more',
                      onTap: () => _open(const SettingsScreen()),
                    ),
                  ]),

                  _section('Support', [
                    _tile(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & Support',
                      subtitle: 'Quick answers',
                      onTap: () => _open(const HelpScreen()),
                    ),
                    _tile(
                      icon: Icons.info_outline_rounded,
                      title: 'About MiniTube',
                      subtitle: 'Version 1.0.0',
                      onTap: _showAbout,
                    ),
                  ]),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _logout,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Log out',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 110),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}