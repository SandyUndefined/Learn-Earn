import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';

final gamificationRepositoryProvider = Provider<GamificationRepository>((ref) {
  return GamificationRepository(ref.watch(supabaseClientProvider));
});

final gamificationSnapshotProvider = FutureProvider<GamificationSnapshot>((
  ref,
) async {
  return ref.watch(gamificationRepositoryProvider).loadSnapshot();
});

class GamificationRepository {
  GamificationRepository(this._client);

  final SupabaseClient? _client;

  Future<GamificationSnapshot> loadSnapshot() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;

    if (client == null || userId == null) {
      return sampleGamificationSnapshot;
    }

    try {
      final results = await Future.wait([
        client.from('wallets').select().eq('user_id', userId).maybeSingle(),
        client.from('streaks').select().eq('user_id', userId).maybeSingle(),
        client.from('daily_quests').select().eq('is_active', true).limit(3),
        client
            .from('user_daily_quests')
            .select('daily_quest_id, completed_at')
            .eq('user_id', userId),
        client.from('achievements').select().eq('is_active', true),
        client
            .from('user_achievements')
            .select('achievement_id')
            .eq('user_id', userId),
        client
            .from('unlockables')
            .select()
            .eq('is_active', true)
            .order('required_level'),
        client
            .from('leaderboards')
            .select('rank, xp, user_id, users(display_name)')
            .eq('period', 'all_time')
            .eq('scope', 'global')
            .order('rank')
            .limit(10),
        client
            .from('friendships')
            .select('status, addressee_id, requester_id')
            .or('requester_id.eq.$userId,addressee_id.eq.$userId')
            .limit(10),
      ]);

      final wallet = _asMap(results[0]);
      final streak = _asMap(results[1]);
      final xp = _asInt(wallet['lifetime_xp']);
      final coins = _asInt(wallet['coin_balance']);
      final streakDays = _asInt(streak['current_count']);
      final progress = ProgressSnapshot(
        xp: xp,
        coins: coins,
        streakDays: streakDays,
        levelProgress: learnEarnLevelProgression.progressFor(xp),
      );

      return GamificationSnapshot(
        progress: progress,
        dailyQuests: _dailyQuests(results[2], results[3]),
        achievements: _achievements(results[4], results[5]),
        unlockables: _unlockables(
          results[6],
          progress.levelProgress.current.level,
        ),
        leaderboard: _leaderboard(results[7], userId),
        friends: _friends(results[8], userId),
      );
    } catch (_) {
      return sampleGamificationSnapshot;
    }
  }

  Future<RewardBundle> completeDailyQuest(String questId) async {
    final client = _client;

    if (client == null) {
      return const XpEngine().calculate(
        activityType: XpActivityType.dailyQuest,
      );
    }

    try {
      final response = await client.functions.invoke(
        'claim-daily-quest',
        body: {'dailyQuestId': questId},
      );

      final data = response.data;
      if (data is Map && data['reward'] is Map) {
        final reward = data['reward'] as Map;
        return RewardBundle(
          xp: _asInt(reward['xp']),
          coins: _asInt(reward['coins']),
          reason: '${reward['reason'] ?? 'Daily quest complete'}',
        );
      }
    } catch (_) {
      // Keep local quest feedback available offline.
    }

    return const XpEngine().calculate(activityType: XpActivityType.dailyQuest);
  }

  List<DailyQuest> _dailyQuests(Object? quests, Object? completions) {
    final completedIds = _asList(
      completions,
    ).map((item) => _asMap(item)['daily_quest_id']).whereType<String>().toSet();

    return _asList(quests).map((item) {
      final row = _asMap(item);
      final id = '${row['id']}';
      return DailyQuest(
        id: id,
        title: '${row['title'] ?? 'Daily quest'}',
        description: '${row['description'] ?? ''}',
        type: DailyQuestType.values.firstWhere(
          (type) => type.name == row['quest_type'],
          orElse: () => DailyQuestType.lesson,
        ),
        reward: RewardBundle(
          xp: _asInt(row['xp_reward']),
          coins: _asInt(row['coin_reward']),
          reason: 'Daily quest',
        ),
        isComplete: completedIds.contains(id),
      );
    }).toList();
  }

  List<AchievementDefinition> _achievements(
    Object? achievements,
    Object? unlocked,
  ) {
    final unlockedIds = _asList(
      unlocked,
    ).map((item) => _asMap(item)['achievement_id']).whereType<String>().toSet();

    return _asList(achievements).map((item) {
      final row = _asMap(item);
      return AchievementDefinition(
        code: '${row['code']}',
        title: '${row['title'] ?? 'Badge'}',
        description: '${row['description'] ?? ''}',
        iconName: '${row['badge_icon'] ?? 'workspace_premium'}',
        isUnlocked: unlockedIds.contains(row['id']),
      );
    }).toList();
  }

  List<UnlockableItem> _unlockables(Object? unlockables, int currentLevel) {
    return _asList(unlockables).map((item) {
      final row = _asMap(item);
      final requiredLevel = _asInt(row['required_level']);
      return UnlockableItem(
        code: '${row['code']}',
        title: '${row['title'] ?? 'Unlockable'}',
        description: '${row['description'] ?? ''}',
        requiredLevel: requiredLevel,
        isUnlocked: currentLevel >= requiredLevel,
      );
    }).toList();
  }

  List<LeaderboardEntry> _leaderboard(Object? entries, String userId) {
    final parsed = _asList(entries).map((item) {
      final row = _asMap(item);
      final user = _asMap(row['users']);
      return LeaderboardEntry(
        rank: _asInt(row['rank']),
        displayName: '${user['display_name'] ?? 'Learner'}',
        xp: _asInt(row['xp']),
        isCurrentUser: row['user_id'] == userId,
      );
    }).toList();

    return parsed.isEmpty ? sampleGamificationSnapshot.leaderboard : parsed;
  }

  List<FriendSummary> _friends(Object? friendships, String userId) {
    final parsed = _asList(friendships).map((item) {
      final row = _asMap(item);
      final otherId = row['requester_id'] == userId
          ? row['addressee_id']
          : row['requester_id'];
      return FriendSummary(
        displayName: 'Friend ${otherId.toString().substring(0, 4)}',
        status: row['status'] == 'accepted'
            ? FriendStatus.accepted
            : FriendStatus.pending,
        streakDays: 0,
      );
    }).toList();

    return parsed.isEmpty ? sampleGamificationSnapshot.friends : parsed;
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return {};
}

List<Object?> _asList(Object? value) {
  if (value is List) {
    return value.cast<Object?>();
  }
  return const [];
}

int _asInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.round();
  }
  return int.tryParse('$value') ?? 0;
}
