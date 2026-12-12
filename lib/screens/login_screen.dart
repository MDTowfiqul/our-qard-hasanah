// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../i18n.dart';
import '../widgets/qard_components.dart';

/// Login gate (2026-12-12 auth round): the link alone shows only
/// this screen — no borrower data before sign-in. Google or
/// email/password; sign-up and password reset included. Bengali UI,
/// HisabBoi emerald styling.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
      // Success: the auth-state stream swaps this screen away.
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = t('Sign-in failed — please try again', 'সাইন-ইন করা যায়নি — আবার চেষ্টা করুন'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _validate() {
    if (!_email.text.contains('@')) {
      setState(() => _error = t('Enter a valid email', 'সঠিক ইমেইল লিখুন'));
      return false;
    }
    if (_password.text.length < 6) {
      setState(() => _error = t('Password must be at least 6 characters', 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে'));
      return false;
    }
    if (_signUp && _name.text.trim().isEmpty) {
      setState(() => _error = t('Enter your name', 'আপনার নাম লিখুন'));
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: QardLogo(size: 76)),
                  const SizedBox(height: 16),
                  Text(
                    t('Qard Hasanah', 'কর্যে হাসানা'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontSize: 30),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    t(
                      'Interest-free loan tracking — for yourself, or your group',
                      'সুদমুক্ত ঋণের হিসাব — নিজের জন্য, বা দলের জন্য',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurface.withAlpha(153)),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _run(widget.auth.signInWithGoogle),
                            icon: const Icon(Icons.login_outlined),
                            label: Text(t('Sign in with Google', 'Google দিয়ে সাইন ইন করুন')),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  t('or with email', 'অথবা ইমেইল দিয়ে'),
                                  style: TextStyle(
                                    color: scheme.onSurface.withAlpha(153),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_signUp) ...[
                            TextField(
                              controller: _name,
                              decoration: InputDecoration(
                                labelText: t('Your name', 'আপনার নাম'),
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: t('Email', 'ইমেইল'),
                              prefixIcon: const Icon(Icons.mail_outline),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: t('Password', 'পাসওয়ার্ড'),
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                            onSubmitted: (_) {
                              if (_validate()) {
                                _run(
                                  () => _signUp
                                      ? widget.auth.signUpWithEmail(
                                          _name.text,
                                          _email.text,
                                          _password.text,
                                        )
                                      : widget.auth.signInWithEmail(
                                          _email.text,
                                          _password.text,
                                        ),
                                );
                              }
                            },
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _error!,
                              style: TextStyle(color: scheme.error),
                            ),
                          ],
                          if (_notice != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _notice!,
                              style: TextStyle(color: scheme.primary),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    if (_validate()) {
                                      _run(
                                        () => _signUp
                                            ? widget.auth.signUpWithEmail(
                                                _name.text,
                                                _email.text,
                                                _password.text,
                                              )
                                            : widget.auth.signInWithEmail(
                                                _email.text,
                                                _password.text,
                                              ),
                                      );
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _signUp
                                        ? t('Create account', 'অ্যাকাউন্ট তৈরি করুন')
                                        : t('Sign in', 'সাইন ইন করুন'),
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() => _signUp = !_signUp),
                                child: Text(
                                  _signUp
                                      ? t(
                                          'Already have an account? Sign in',
                                          'আগেই অ্যাকাউন্ট আছে? সাইন ইন',
                                        )
                                      : t(
                                          'New here? Create an account',
                                          'নতুন? অ্যাকাউন্ট তৈরি করুন',
                                        ),
                                ),
                              ),
                              if (!_signUp)
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () async {
                                          if (!_email.text.contains('@')) {
                                            setState(
                                              () => _error = t(
                                                'Enter your email first',
                                                'আগে ইমেইল লিখুন',
                                              ),
                                            );
                                            return;
                                          }
                                          await _run(
                                            () => widget.auth.sendPasswordReset(
                                              _email.text,
                                            ),
                                          );
                                          if (mounted && _error == null) {
                                            setState(
                                              () => _notice = t(
                                                'A password reset link was sent to your email',
                                                'পাসওয়ার্ড বদলের লিংক ইমেইলে পাঠানো হয়েছে',
                                              ),
                                            );
                                          }
                                        },
                                  child: Text(t('Forgot password?', 'পাসওয়ার্ড ভুলে গেছেন?')),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t(
                      'Only you and your group members can see your data.',
                      'আপনার তথ্য শুধু আপনি ও আপনার দলের সদস্যরাই দেখতে পাবেন।',
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurface.withAlpha(153)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
