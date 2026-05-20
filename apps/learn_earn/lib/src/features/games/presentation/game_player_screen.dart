import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/game_repository.dart';
import 'flame_mini_games.dart';

class GamePlayerScreen extends ConsumerStatefulWidget {
  const GamePlayerScreen({required this.gameType, super.key});

  final MiniGameType gameType;

  @override
  ConsumerState<GamePlayerScreen> createState() => _GamePlayerScreenState();
}

class _GamePlayerScreenState extends ConsumerState<GamePlayerScreen> {
  GameSessionSummary? _summary;
  late LearnEarnMiniGame _game;

  @override
  void initState() {
    super.initState();
    _game = _createGame(widget.gameType);
  }

  @override
  Widget build(BuildContext context) {
    final definition = sampleMiniGames.firstWhere(
      (game) => game.type == widget.gameType,
    );

    return Scaffold(
      appBar: AppBar(title: Text(definition.title)),
      body: SafeArea(
        child: _summary == null
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: GameWidget(game: _game),
                ),
              )
            : _GameCompleteView(
                definition: definition,
                summary: _summary!,
                onReplay: () {
                  setState(() {
                    _summary = null;
                    _game = _createGame(widget.gameType);
                  });
                },
                onDone: () => context.go('/games'),
              ),
      ),
    );
  }

  LearnEarnMiniGame _createGame(MiniGameType type) {
    return switch (type) {
      MiniGameType.savingChallenge => SavingChallengeGame(
        onComplete: _complete,
      ),
      MiniGameType.budgetSimulator => BudgetSimulatorGame(
        onComplete: _complete,
      ),
      MiniGameType.investmentSimulator => InvestmentSimulatorGame(
        onComplete: _complete,
      ),
    };
  }

  Future<void> _complete(int score, int durationSeconds) async {
    final summary = await ref
        .read(gameRepositoryProvider)
        .completeSession(
          gameType: widget.gameType,
          score: score,
          durationSeconds: durationSeconds,
        );

    if (mounted) {
      setState(() => _summary = summary);
    }
  }
}

class _GameCompleteView extends StatelessWidget {
  const _GameCompleteView({
    required this.definition,
    required this.summary,
    required this.onReplay,
    required this.onDone,
  });

  final MiniGameDefinition definition;
  final GameSessionSummary summary;
  final VoidCallback onReplay;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: LearnEarnPalette.sunshine,
              foregroundColor: LearnEarnPalette.ink,
              child: Icon(Icons.sports_esports, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              '${definition.title} complete',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text('Score ${summary.score}'),
            const SizedBox(height: 4),
            Text('+${summary.reward.xp} XP • +${summary.reward.coins} coins'),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReplay,
                    icon: const Icon(Icons.replay),
                    label: const Text('Replay'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onDone,
                    icon: const Icon(Icons.check),
                    label: const Text('Done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
