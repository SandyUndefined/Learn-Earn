import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ParentOnboardingScreen extends StatelessWidget {
  const ParentOnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parent setup')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Approve, link, and track learning.',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            const _ParentStep(
              icon: Icons.verified_user_outlined,
              title: 'Consent first',
              message: 'Child progress is unlocked only after parent approval.',
            ),
            const _ParentStep(
              icon: Icons.link_outlined,
              title: 'Link child profiles',
              message:
                  'Each child account can be connected to a parent account.',
            ),
            const _ParentStep(
              icon: Icons.insights_outlined,
              title: 'Weekly insights',
              message:
                  'View streaks, XP, completed lessons, and safety topics.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.go('/signup'),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Create parent account'),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Log in as parent'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentStep extends StatelessWidget {
  const _ParentStep({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(message),
        ),
      ),
    );
  }
}
