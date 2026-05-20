class LearnEarnProduct {
  const LearnEarnProduct({
    required this.name,
    required this.tagline,
    required this.targetAudience,
    required this.modules,
  });

  final String name;
  final String tagline;
  final String targetAudience;
  final List<ProductModule> modules;
}

class ProductModule {
  const ProductModule({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;
}

enum XpActivityType { lesson, quiz, game, dailyQuest, streak }

class RewardBundle {
  const RewardBundle({required this.xp, required this.coins, this.reason = ''});

  final int xp;
  final int coins;
  final String reason;
}

class XpEngine {
  const XpEngine();

  RewardBundle calculate({
    required XpActivityType activityType,
    double performance = 1,
    int streakDays = 0,
  }) {
    final normalizedPerformance = performance.clamp(0, 1);
    final base = switch (activityType) {
      XpActivityType.lesson => const RewardBundle(
        xp: 25,
        coins: 6,
        reason: 'Lesson complete',
      ),
      XpActivityType.quiz => const RewardBundle(
        xp: 20,
        coins: 5,
        reason: 'Quiz complete',
      ),
      XpActivityType.game => const RewardBundle(
        xp: 18,
        coins: 4,
        reason: 'Game session complete',
      ),
      XpActivityType.dailyQuest => const RewardBundle(
        xp: 30,
        coins: 8,
        reason: 'Daily quest complete',
      ),
      XpActivityType.streak => const RewardBundle(
        xp: 10,
        coins: 3,
        reason: 'Streak bonus',
      ),
    };
    final streakMultiplier = 1 + (streakDays.clamp(0, 14) * 0.02);

    return RewardBundle(
      xp: (base.xp * normalizedPerformance * streakMultiplier).round(),
      coins: (base.coins * normalizedPerformance).round(),
      reason: base.reason,
    );
  }
}

class LevelDefinition {
  const LevelDefinition({
    required this.level,
    required this.title,
    required this.requiredXp,
  });

  final int level;
  final String title;
  final int requiredXp;
}

class LevelProgress {
  const LevelProgress({
    required this.current,
    required this.next,
    required this.progress,
  });

  final LevelDefinition current;
  final LevelDefinition? next;
  final double progress;
}

class LevelProgression {
  const LevelProgression(this.levels);

  final List<LevelDefinition> levels;

  LevelProgress progressFor(int xp) {
    final sorted = [...levels]
      ..sort((a, b) => a.requiredXp.compareTo(b.requiredXp));
    var current = sorted.first;
    LevelDefinition? next;

    for (var index = 0; index < sorted.length; index += 1) {
      final level = sorted[index];
      if (xp >= level.requiredXp) {
        current = level;
        next = index + 1 < sorted.length ? sorted[index + 1] : null;
      }
    }

    if (next == null) {
      return LevelProgress(current: current, next: null, progress: 1);
    }

    final span = next.requiredXp - current.requiredXp;
    final earnedInLevel = xp - current.requiredXp;
    return LevelProgress(
      current: current,
      next: next,
      progress: span <= 0 ? 1 : (earnedInLevel / span).clamp(0, 1),
    );
  }
}

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.xp,
    required this.coins,
    required this.streakDays,
    required this.levelProgress,
  });

  factory ProgressSnapshot.initial() {
    const xp = 420;
    return ProgressSnapshot(
      xp: xp,
      coins: 180,
      streakDays: 5,
      levelProgress: learnEarnLevelProgression.progressFor(xp),
    );
  }

  final int xp;
  final int coins;
  final int streakDays;
  final LevelProgress levelProgress;

  String get currentLevel => levelProgress.current.title;
}

enum DailyQuestType { lesson, quiz, game, safety }

class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.reward,
    required this.isComplete,
  });

  final String id;
  final String title;
  final String description;
  final DailyQuestType type;
  final RewardBundle reward;
  final bool isComplete;
}

class AchievementDefinition {
  const AchievementDefinition({
    required this.code,
    required this.title,
    required this.description,
    required this.iconName,
    required this.isUnlocked,
  });

  final String code;
  final String title;
  final String description;
  final String iconName;
  final bool isUnlocked;
}

class UnlockableItem {
  const UnlockableItem({
    required this.code,
    required this.title,
    required this.description,
    required this.requiredLevel,
    required this.isUnlocked,
  });

  final String code;
  final String title;
  final String description;
  final int requiredLevel;
  final bool isUnlocked;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.displayName,
    required this.xp,
    required this.isCurrentUser,
  });

  final int rank;
  final String displayName;
  final int xp;
  final bool isCurrentUser;
}

enum FriendStatus { pending, accepted }

class FriendSummary {
  const FriendSummary({
    required this.displayName,
    required this.status,
    required this.streakDays,
  });

  final String displayName;
  final FriendStatus status;
  final int streakDays;
}

class GamificationSnapshot {
  const GamificationSnapshot({
    required this.progress,
    required this.dailyQuests,
    required this.achievements,
    required this.unlockables,
    required this.leaderboard,
    required this.friends,
  });

  final ProgressSnapshot progress;
  final List<DailyQuest> dailyQuests;
  final List<AchievementDefinition> achievements;
  final List<UnlockableItem> unlockables;
  final List<LeaderboardEntry> leaderboard;
  final List<FriendSummary> friends;

  int get completedQuestCount =>
      dailyQuests.where((quest) => quest.isComplete).length;
}

const learnEarnLevelProgression = LevelProgression([
  LevelDefinition(level: 1, title: 'Money Rookie', requiredXp: 0),
  LevelDefinition(level: 2, title: 'Smart Saver', requiredXp: 150),
  LevelDefinition(level: 3, title: 'Budget Builder', requiredXp: 350),
  LevelDefinition(level: 4, title: 'Beginner Investor', requiredXp: 650),
  LevelDefinition(level: 5, title: 'Money Mentor', requiredXp: 1000),
]);

const learnEarnProduct = LearnEarnProduct(
  name: 'Learn&Earn',
  tagline: 'Play. Learn. Grow Rich Smart.',
  targetAudience: 'Children aged 9-13 in India',
  modules: [
    ProductModule(
      id: 'money-basics',
      title: 'Money Basics',
      description: 'Needs vs wants, saving goals, and bank account basics.',
    ),
    ProductModule(
      id: 'smart-spending',
      title: 'Smart Spending',
      description: 'Budget choices, digital payments, and safe decisions.',
    ),
    ProductModule(
      id: 'beginner-investor',
      title: 'Beginner Investor',
      description: 'Simple investing concepts introduced through stories.',
    ),
  ],
);

final sampleGamificationSnapshot = GamificationSnapshot(
  progress: ProgressSnapshot.initial(),
  dailyQuests: const [
    DailyQuest(
      id: 'daily-budget-story',
      title: 'Finish one story quest',
      description: 'Help Mira make one budget choice.',
      type: DailyQuestType.lesson,
      reward: RewardBundle(xp: 30, coins: 8, reason: 'Daily story quest'),
      isComplete: false,
    ),
    DailyQuest(
      id: 'daily-safety-quiz',
      title: 'Answer a safety quiz',
      description: 'Spot one payment scam warning sign.',
      type: DailyQuestType.quiz,
      reward: RewardBundle(xp: 20, coins: 5, reason: 'Safety quiz'),
      isComplete: true,
    ),
    DailyQuest(
      id: 'daily-mini-game',
      title: 'Play a mini-game',
      description: 'Complete one spending simulator round.',
      type: DailyQuestType.game,
      reward: RewardBundle(xp: 18, coins: 4, reason: 'Mini-game'),
      isComplete: false,
    ),
  ],
  achievements: [
    const AchievementDefinition(
      code: 'first_reward',
      title: 'First Win',
      description: 'Earn your first reward.',
      iconName: 'workspace_premium',
      isUnlocked: true,
    ),
    const AchievementDefinition(
      code: 'xp_100',
      title: 'XP Explorer',
      description: 'Collect 100 XP.',
      iconName: 'bolt',
      isUnlocked: true,
    ),
    const AchievementDefinition(
      code: 'streak_7',
      title: 'Weekly Streak',
      description: 'Learn seven days in a row.',
      iconName: 'local_fire_department',
      isUnlocked: false,
    ),
  ],
  unlockables: [
    const UnlockableItem(
      code: 'avatar_cape',
      title: 'Hero Cape',
      description: 'Avatar accessory for consistent learners.',
      requiredLevel: 2,
      isUnlocked: true,
    ),
    const UnlockableItem(
      code: 'budget_city',
      title: 'Budget City',
      description: 'A new map for spending simulator challenges.',
      requiredLevel: 3,
      isUnlocked: true,
    ),
    const UnlockableItem(
      code: 'investor_lab',
      title: 'Investor Lab',
      description: 'Advanced story quests for beginner investing.',
      requiredLevel: 4,
      isUnlocked: false,
    ),
  ],
  leaderboard: [
    const LeaderboardEntry(
      rank: 1,
      displayName: 'Aarav',
      xp: 760,
      isCurrentUser: false,
    ),
    const LeaderboardEntry(
      rank: 2,
      displayName: 'You',
      xp: 420,
      isCurrentUser: true,
    ),
    const LeaderboardEntry(
      rank: 3,
      displayName: 'Mira',
      xp: 390,
      isCurrentUser: false,
    ),
  ],
  friends: [
    const FriendSummary(
      displayName: 'Aarav',
      status: FriendStatus.accepted,
      streakDays: 6,
    ),
    const FriendSummary(
      displayName: 'Mira',
      status: FriendStatus.pending,
      streakDays: 3,
    ),
  ],
);
