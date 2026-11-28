import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../auth/services/auth_service.dart';
import '../../core/widgets/gradient_button.dart';
import '../services/admin_service.dart';

class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(color: Colors.red.withValues(alpha: .12), shape: BoxShape.circle),
              child: const Icon(Icons.block_rounded, size: 46, color: Colors.red),
            ),
            const SizedBox(height: 20),
            const Text('Account blocked', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text('Admin un account ah block pannirukkaanga.\nSupport ah contact pannu.', textAlign: TextAlign.center, style: TextStyle(color: context.muted)),
            const SizedBox(height: 26),
            SizedBox(width: 220, child: GradientButton(label: 'Sign out', icon: Icons.logout_rounded, onTap: AuthService.signOut)),
          ]),
        ),
      ),
    );
  }
}

/// (optional) vera edathula wrap panna
class BlockedGuard extends StatefulWidget {
  final Widget child;
  const BlockedGuard({super.key, required this.child});
  @override
  State<BlockedGuard> createState() => _BlockedGuardState();
}

class _BlockedGuardState extends State<BlockedGuard> {
  late final Stream<bool> _blocked = AdminService.isBlocked();

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _blocked,
        builder: (_, s) => s.data == true ? const BlockedScreen() : widget.child,
      );
}
