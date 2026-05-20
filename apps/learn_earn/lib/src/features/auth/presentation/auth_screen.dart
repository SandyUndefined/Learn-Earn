import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../../shared/widgets/empty_state.dart';
import '../data/auth_repository.dart';

enum AuthMode { login, signup }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({required this.mode, super.key});

  final AuthMode mode;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _role = 'child';
  var _isSubmitting = false;
  String? _error;

  bool get _isSignup => widget.mode == AuthMode.signup;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isSignup ? 'Create account' : 'Log in')),
      body: SafeArea(
        child: !auth.isConfigured
            ? EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Supabase is not configured',
                message:
                    'Start Flutter with SUPABASE_URL and SUPABASE_ANON_KEY to enable authentication.',
                action: TextButton(
                  onPressed: () => context.go('/onboarding'),
                  child: const Text('Back'),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      _isSignup
                          ? 'Set up a safe learning account.'
                          : 'Welcome back.',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline),
                      ),
                      validator: (value) {
                        if (value == null || !value.contains('@')) {
                          return 'Enter a valid email.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Use at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    if (_isSignup) ...[
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'child',
                            icon: Icon(Icons.face_outlined),
                            label: Text('Child'),
                          ),
                          ButtonSegment(
                            value: 'parent',
                            icon: Icon(Icons.family_restroom_outlined),
                            label: Text('Parent'),
                          ),
                        ],
                        selected: {_role},
                        onSelectionChanged: (selection) {
                          setState(() => _role = selection.first);
                        },
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _isSignup ? Icons.person_add_alt : Icons.login,
                            ),
                      label: Text(_isSignup ? 'Create account' : 'Log in'),
                    ),
                    TextButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => context.go(_isSignup ? '/login' : '/signup'),
                      child: Text(
                        _isSignup
                            ? 'Already have an account? Log in'
                            : 'Need an account? Sign up',
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final auth = ref.read(authRepositoryProvider);
      final analytics = ref.read(appAnalyticsProvider);
      final user = _isSignup
          ? await auth.signUp(
              email: _emailController.text.trim(),
              password: _passwordController.text,
              role: _role,
            )
          : await auth.signIn(
              email: _emailController.text.trim(),
              password: _passwordController.text,
            );

      if (user != null) {
        await analytics.identify(user.id, role: _isSignup ? _role : null);
      }

      await analytics.track(
        _isSignup ? 'account_signed_up' : 'account_logged_in',
        properties: {'role': _role},
      );

      if (!mounted) {
        return;
      }

      context.go(_isSignup && _role == 'child' ? '/child-profile' : '/home');
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
