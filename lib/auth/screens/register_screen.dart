import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../widgets/auth_shell.dart';
import '../widgets/google_button.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/states.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _pass = TextEditingController(),
      _confirm = TextEditingController();
  bool _obscure = true, _loading = false, _googleLoading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_googleLoading) return;
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await AuthService.register(_name.text, _email.text, _pass.text);
      // AuthGate user ah MainNav ku thaanaaga maathidum
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
      return;
    } catch (e) {
      if (mounted) snack(context, AuthService.friendly(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    try {
      final user = await AuthService.signInWithGoogle();
      if (user != null && mounted) {
        // Same as after a normal registration: go back to AuthGate
        Navigator.popUntil(context, (r) => r.isFirst);
        return;
      }
    } catch (e) {
      if (mounted) snack(context, AuthService.friendly(e));
    }
    if (mounted) setState(() => _googleLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      showBack: true,
      title: 'Create account ✨',
      subtitle: 'Start your own channel',
      child: Form(
        key: _form,
        child: Column(children: [
          // NOTE: "border:" inga kudukkaadha. Theme (app_theme.dart) paathukkum.
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              hintText: 'Enter your full name',
              prefixIcon: Icon(Icons.person_outline_rounded),
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Please enter your name'
                : null,
          ),
          const SizedBox(height: 18),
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
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Minimum 6 characters',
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
          const SizedBox(height: 18),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _register(),
            decoration: const InputDecoration(
              labelText: 'Confirm Password',
              hintText: 'Re-enter your password',
              prefixIcon: Icon(Icons.lock_reset_rounded),
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            validator: (v) =>
                v != _pass.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 24),
          GradientButton(
              label: 'Create account', loading: _loading, onTap: _register),
          const SizedBox(height: 20),
          const OrDivider(),
          const SizedBox(height: 20),
          GoogleSignInButton(
            label: 'Sign up with Google',
            loading: _googleLoading,
            onTap: (_loading || _googleLoading) ? null : _google,
          ),
        ]),
      ),
    );
  }
}