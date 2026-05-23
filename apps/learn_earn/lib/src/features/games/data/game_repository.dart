import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../gamification/data/gamification_repository.dart';

final gameRepositoryProvider = Provider<GameRepository>((ref) {
  return GameRepository(ref.watch(supabaseClientProvider), ref);
});

class GameRepository {
  GameRepository(this._client, this._ref);

  final SupabaseClient? _client;
  final Ref _ref;

  Future<GameSessionSummary> completeSession({
    required MiniGameType gameType,
    required int score,
    required int durationSeconds,
  }) async {
    final reward = _rewardFor(score: score, gameType: gameType);
    final client = _client;

    if (client != null) {
      try {
        await client.functions.invoke(
          'complete-game-session',
          body: {
            'gameType': gameType.name,
            'score': score,
            'durationSeconds': durationSeconds,
          },
        );
        _ref.invalidate(gamificationSnapshotProvider);
      } catch (_) {
        // Keep the game loop responsive offline; server rewards remain canonical.
      }
    }

    return GameSessionSummary(
      gameType: gameType,
      score: score,
      durationSeconds: durationSeconds,
      reward: reward,
    );
  }

  RewardBundle _rewardFor({
    required int score,
    required MiniGameType gameType,
  }) {
    final performance = (score / _targetScore(gameType))
        .clamp(0.25, 1)
        .toDouble();
    return const XpEngine().calculate(
      activityType: XpActivityType.game,
      performance: performance,
      streakDays: 3,
    );
  }

  int _targetScore(MiniGameType gameType) {
    return switch (gameType) {
      MiniGameType.savingChallenge => 240,
      MiniGameType.budgetSimulator => 300,
      MiniGameType.investmentSimulator => 360,
    };
  }
}
