// ignore_for_file: curly_braces_in_flow_control_structures

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../admin/screens/admin_dashboard_screen.dart';
import '../../admin/widgets/blocked_guard.dart';
import '../../core/app_theme.dart';
import '../services/auth_service.dart';
import '../../core/widgets/main_shell.dart';
import 'login_screen.dart';

/// Not logged in -> LoginScreen
/// role == admin  -> AdminDashboardScreen (web admin panel)
/// blocked        -> BlockedScreen
/// otherwise      -> MainNav (user app)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.changes,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting)
          return const _Loader();
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return _RoleRouter(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class _RoleRouter extends StatefulWidget {
  final String uid;
  const _RoleRouter({super.key, required this.uid});
  @override
  State<_RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<_RoleRouter> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _adminDoc =
      FirebaseFirestore.instance
          .collection('admins')
          .doc(widget.uid)
          .snapshots();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userDoc =
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots();

  Widget _error(Object? e) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: AppColors.accent,
            ),
            const SizedBox(height: 12),
            Text('Failed to load profile\n$e', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextButton(
              onPressed: AuthService.signOut,
              child: const Text('Sign out'),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // 1) admins/{uid} irukka? (live)
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _adminDoc,
      builder: (context, adminSnap) {
        if (adminSnap.hasError) return _error(adminSnap.error);
        if (!adminSnap.hasData) return const _Loader();

        if (adminSnap.data!.exists) return const AdminDashboardScreen();

        // 2) admin illa -> users/{uid} paathu banned check (live)
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _userDoc,
          builder: (context, userSnap) {
            if (userSnap.hasError) return _error(userSnap.error);
            if (!userSnap.hasData) return const _Loader();

            final m = userSnap.data!.data() ?? {};
            if (m['banned'] == true || m['blocked'] == true)
              return const BlockedScreen();
            return const MainShell();
          },
        );
      },
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
  );
}
