// ignore_for_file: unnecessary_underscores, curly_braces_in_flow_control_structures

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/format.dart';
import '../../user/screens/channel_screen.dart';
import '../../core/widgets/avatar_ring.dart';
import '../../core/widgets/states.dart';
import '../models/app_user.dart';
import '../services/admin_service.dart';
import '../widgets/admin_widgets.dart';
import '../widgets/studio_widgets.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late final Stream<List<AppUser>> _users = AdminService.users();
  String q = '', filter = 'All';

  bool _match(AppUser u) {
    final k = q.trim().toLowerCase();
    if (k.isNotEmpty &&
        !(u.name.toLowerCase().contains(k) ||
            u.email.toLowerCase().contains(k)))
      return false;
    if (filter == 'Admins') return u.isAdmin;
    if (filter == 'Blocked') return u.blocked;
    return true;
  }

  Future<void> _block(AppUser u) async {
    final to = !u.blocked;
    if (!await confirmDialog(
      context,
      to ? 'Block user?' : 'Unblock user?',
      to
          ? '${u.name} will no longer be able to use the app.'
          : '${u.name} will be able to use the app again.',
      action: to ? 'Block' : 'Unblock',
      danger: to,
    ))
      return;
    await AdminService.setBlocked(u.uid, to);
    if (mounted)
      snack(
        context,
        to ? 'User blocked successfully' : 'User unblocked successfully',
      );
  }

  Future<void> _role(AppUser u) async {
    final to = u.isAdmin ? 'user' : 'admin';
    if (!await confirmDialog(
      context,
      u.isAdmin ? 'Remove admin?' : 'Make admin?',
      '${u.name}\'s role will be changed to "$to".',
      action: 'Confirm',
      danger: false,
    ))
      return;
    await AdminService.setRole(u.uid, to);
    if (mounted) snack(context, 'Role updated successfully');
  }

  Future<void> _delete(AppUser u) async {
    if (!await confirmDialog(
      context,
      'Delete user data?',
      '${u.name}\'s profile and all their videos will be deleted.\n(Auth account must be deleted via the Firebase console.)',
    ))
      return;
    await AdminService.deleteUserData(u.uid);
    if (mounted) snack(context, 'User data deleted successfully');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final pad = c.maxWidth >= 640 ? 24.0 : 16.0;
        final wide = c.maxWidth >= 900;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 20, pad, 12),
              child: const StudioHeading('Users'),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: StudioTabs(
                options: const ['All', 'Admins', 'Blocked'],
                selected: filter,
                onSelected: (v) => setState(() => filter = v),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 14, pad, 14),
              child: SizedBox(
                width: 460,
                child: StudioSearchField(
                  hint: 'Search name or email',
                  onChanged: (v) => setState(() => q = v),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: _users,
                builder: (context, snap) {
                  if (snap.hasError)
                    return EmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Failed to load',
                      subtitle: '${snap.error}',
                    );
                  if (!snap.hasData) return const LoadingView();
                  final list = snap.data!.where(_match).toList();
                  if (list.isEmpty)
                    return const EmptyState(
                      icon: Icons.people_outline_rounded,
                      title: 'No users found',
                    );
                  return Padding(
                    padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
                    child: StudioPanel(
                      child: Column(
                        children: [
                          if (wide)
                            Container(
                              color: context.muted.withValues(alpha: .06),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: const Row(
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: StudioHeadCell('User'),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: StudioHeadCell('Role'),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: StudioHeadCell('Status'),
                                  ),
                                  SizedBox(
                                    width: 110,
                                    child: StudioHeadCell(
                                      'Subscribers',
                                      align: TextAlign.right,
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Padding(
                                      padding: EdgeInsets.only(left: 24),
                                      child: StudioHeadCell('Joined'),
                                    ),
                                  ),
                                  SizedBox(width: 48),
                                ],
                              ),
                            ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: list.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: studioLine(context),
                              ),
                              itemBuilder: (_, i) {
                                final u = list[i];
                                return _UserRow(
                                  u: u,
                                  wide: wide,
                                  me: u.uid == AdminService.myUid,
                                  onChannel: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChannelScreen(
                                        channelId: u.uid,
                                        name: u.name,
                                        avatar: u.avatar,
                                      ),
                                    ),
                                  ),
                                  onBlock: () => _block(u),
                                  onRole: () => _role(u),
                                  onDelete: () => _delete(u),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _UserRow extends StatelessWidget {
  final AppUser u;
  final bool wide, me;
  final VoidCallback onChannel, onBlock, onRole, onDelete;
  const _UserRow({
    required this.u,
    required this.wide,
    required this.me,
    required this.onChannel,
    required this.onBlock,
    required this.onRole,
    required this.onDelete,
  });

  Widget _menu(BuildContext context) => PopupMenuButton<String>(
    icon: Icon(Icons.more_vert, color: context.muted),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    onSelected: (s) {
      if (s == 'channel') onChannel();
      if (s == 'block') onBlock();
      if (s == 'role') onRole();
      if (s == 'delete') onDelete();
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'channel', child: Text('View channel')),
      if (!me)
        PopupMenuItem(
          value: 'block',
          child: Text(u.blocked ? 'Unblock' : 'Block'),
        ),
      if (!me)
        PopupMenuItem(
          value: 'role',
          child: Text(u.isAdmin ? 'Remove admin' : 'Make admin'),
        ),
      if (!me)
        const PopupMenuItem(
          value: 'delete',
          child: Text('Delete data', style: TextStyle(color: Colors.red)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final who = Row(
      children: [
        AvatarRing(url: u.avatar, size: 42, ring: u.isAdmin),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      u.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                  if (me) ...[
                    const SizedBox(width: 6),
                    const AdminBadge('You', color: Colors.grey),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                u.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: context.muted),
              ),
            ],
          ),
        ),
      ],
    );

    if (!wide) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  who,
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (u.isAdmin) const AdminBadge('Admin'),
                      if (u.blocked)
                        const AdminBadge('Blocked', color: Colors.red),
                      Text(
                        '${fmtCount(u.subscribers)} subs  •  joined ${u.createdAt == null ? '-' : timeAgo(u.createdAt!)}',
                        style: TextStyle(fontSize: 11.5, color: context.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _menu(context),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(flex: 5, child: who),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: u.isAdmin
                  ? const AdminBadge('Admin')
                  : Text(
                      'User',
                      style: TextStyle(fontSize: 13, color: context.muted),
                    ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 9,
                  color: u.blocked ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 8),
                Text(
                  u.blocked ? 'Blocked' : 'Active',
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Text(
              fmtCount(u.subscribers),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(left: 24),
              child: Text(
                u.createdAt == null ? '-' : timeAgo(u.createdAt!),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          SizedBox(width: 48, child: _menu(context)),
        ],
      ),
    );
  }
}
