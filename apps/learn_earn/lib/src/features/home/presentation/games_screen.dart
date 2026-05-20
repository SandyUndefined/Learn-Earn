import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/app_page.dart';

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Games',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Practice money decisions through play.',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final game in sampleMiniGames)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _GameCard(definition: game),
            ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.definition});

  final MiniGameDefinition definition;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => context.go('/game/${definition.type.name}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: _color,
                foregroundColor: LearnEarnPalette.ink,
                child: Icon(_icon),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      definition.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(definition.description),
                    const SizedBox(height: 6),
                    Text(
                      definition.learningGoal,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: LearnEarnPalette.ink.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_arrow),
            ],
          ),
        ),
      ),
    );
  }

  Color get _color {
    return switch (definition.type) {
      MiniGameType.savingChallenge => LearnEarnPalette.emerald,
      MiniGameType.budgetSimulator => LearnEarnPalette.sky,
      MiniGameType.investmentSimulator => LearnEarnPalette.sunshine,
    };
  }

  IconData get _icon {
    return switch (definition.type) {
      MiniGameType.savingChallenge => Icons.savings_outlined,
      MiniGameType.budgetSimulator => Icons.account_balance_wallet_outlined,
      MiniGameType.investmentSimulator => Icons.trending_up,
    };
  }
}
