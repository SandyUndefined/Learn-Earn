import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 16),
            Text(
              learnEarnProduct.name,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              learnEarnProduct.tagline,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            const _OnboardingHero(),
            const SizedBox(height: 24),
            const _ValueTile(
              icon: Icons.auto_stories_outlined,
              title: 'Story-first lessons',
              message: 'Short quests teach needs, wants, saving, and safety.',
            ),
            const _ValueTile(
              icon: Icons.sports_esports_outlined,
              title: 'Mini-games',
              message: 'Kids practice decisions and earn XP for progress.',
            ),
            const _ValueTile(
              icon: Icons.family_restroom_outlined,
              title: 'Parent visibility',
              message: 'Parents approve access and track weekly progress.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => context.go('/signup'),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Create child account'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => context.go('/parent-onboarding'),
              icon: const Icon(Icons.family_restroom_outlined),
              label: const Text('Parent setup'),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('I already have an account'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingHero extends StatelessWidget {
  const _OnboardingHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: LearnEarnPalette.ink,
      ),
      child: Stack(
        children: [
          Positioned(
            left: 22,
            top: 22,
            child: _Token(color: LearnEarnPalette.sunshine, label: 'XP'),
          ),
          Positioned(
            right: 24,
            top: 32,
            child: _Token(color: LearnEarnPalette.sky, label: 'Quiz'),
          ),
          Positioned(
            left: 56,
            bottom: 24,
            child: _Token(color: LearnEarnPalette.emerald, label: 'Save'),
          ),
          Positioned(
            right: 52,
            bottom: 22,
            child: _Token(color: LearnEarnPalette.grape, label: 'Badge'),
          ),
          Center(
            child: Text(
              'Money skills through play',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Token extends StatelessWidget {
  const _Token({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 28,
      backgroundColor: color,
      foregroundColor: LearnEarnPalette.ink,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

class _ValueTile extends StatelessWidget {
  const _ValueTile({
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
