import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/auth_shell.dart';
import '../widgets/google_button.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/states.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _pass = TextEditingController();
  bool _obscure = true, _loading = false, _googleLoading = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_googleLoading) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.signIn(_email.text, _pass.text);
    } catch (e) {
      if (mounted) snack(context, AuthService.friendly(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    try {
      // AuthGate switches to the home screen as soon as Firebase signs the user in.
      // A null result means the user closed the account chooser.
      await AuthService.signInWithGoogle();
    } catch (e) {
      if (mounted) snack(context, AuthService.friendly(e));
    }
    if (mounted) setState(() => _googleLoading = false);
  }

  // Opens the reset-password overlay (works for both admin and user accounts)
  void _forgot() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (_) => _ForgotPasswordDialog(initialEmail: _email.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome back 👋',
      subtitle: 'Sign in to continue to MiniTube',
      child: Form(
        key: _form,
        child: Column(children: [
          // NOTE: "border:" inga kudukkaadha. Theme (app_theme.dart) paathukkum.
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'example@gmail.com',
              prefixIcon: Icon(Icons.mail_outline_rounded),
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            validator: (v) => (v == null || !v.contains('@'))
                ? 'Please enter a valid email'
                : null,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _pass,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _login(),
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              suffixIcon: IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (v) => (v == null || v.length < 6)
                ? 'Password must be at least 6 characters'
                : null,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _forgot,
              child: const Text('Forgot password?',
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 10),
          GradientButton(label: 'Sign in', loading: _loading, onTap: _login),
          const SizedBox(height: 20),
          const OrDivider(),
          const SizedBox(height: 20),
          GoogleSignInButton(
            loading: _googleLoading,
            onTap: (_loading || _googleLoading) ? null : _google,
          ),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text("Don't have an account?  ",
                style: TextStyle(color: context.muted)),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen())),
              child: const Text('Register',
                  style: TextStyle(
                      color: AppColors.accent, fontWeight: FontWeight.w800)),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Professional "Reset your password" overlay.
/// Step 1: confirm / edit email -> Step 2: success message.
class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  const _ForgotPasswordDialog({required this.initialEmail});

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initialEmail);
  bool _loading = false, _sent = false;
  String? _error;
  String _sentTo = '';

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _c.text.trim();
    if (!_emailRe.hasMatch(email)) {
      setState(() => _error = 'Please enter a valid email address');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.resetPassword(email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _sentTo = email;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AuthService.friendly(e);
        _loading = false;
      });
    }
  }

  Widget _badge(IconData icon, {bool success = false}) => Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          gradient: success ? null : AppColors.gradient,
          color: success ? Colors.green.withValues(alpha: 0.12) : null,
          shape: BoxShape.circle,
        ),
        child: Icon(icon,
            size: 34, color: success ? Colors.green : Colors.white),
      );

  Widget _form() => Column(
        key: const ValueKey('form'),
        mainAxisSize: MainAxisSize.min,
        children: [
          _badge(Icons.lock_reset_rounded),
          const SizedBox(height: 20),
          const Text(
            'Reset your password',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter the email address linked to your account and we will send you a secure link to reset your password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _c,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              labelText: 'Email address',
              hintText: 'example@gmail.com',
              prefixIcon: const Icon(Icons.mail_outline_rounded),
              floatingLabelBehavior: FloatingLabelBehavior.always,
              errorText: _error,
            ),
          ),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Send reset link',
            loading: _loading,
            onTap: _send,
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: Text(
              'Back to sign in',
              style: TextStyle(
                color: context.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );

  Widget _success() => Column(
        key: const ValueKey('success'),
        mainAxisSize: MainAxisSize.min,
        children: [
          _badge(Icons.mark_email_read_rounded, success: true),
          const SizedBox(height: 20),
          const Text(
            'Check your inbox',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'We have sent a password reset link to',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _sentTo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Open the email and follow the link to choose a new password. If you do not see it within a few minutes, please check your spam or junk folder.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 13, height: 1.45),
          ),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Done',
            loading: false,
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => setState(() => _sent = false),
            child: const Text(
              'Use a different email / Resend',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 16),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _sent ? _success() : _form(),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: IconButton(
                icon: Icon(Icons.close_rounded, color: context.muted),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}