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

enum MiniGameType { savingChallenge, budgetSimulator, investmentSimulator }

class RewardBundle {
  const RewardBundle({required this.xp, required this.coins, this.reason = ''});

  final int xp;
  final int coins;
  final String reason;
}

class MiniGameDefinition {
  const MiniGameDefinition({
    required this.type,
    required this.title,
    required this.description,
    required this.learningGoal,
    required this.iconName,
  });

  final MiniGameType type;
  final String title;
  final String description;
  final String learningGoal;
  final String iconName;
}

class GameSessionSummary {
  const GameSessionSummary({
    required this.gameType,
    required this.score,
    required this.durationSeconds,
    required this.reward,
  });

  final MiniGameType gameType;
  final int score;
  final int durationSeconds;
  final RewardBundle reward;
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

enum LessonContentType { story, flashcard, interactive }

enum LessonDifficulty { beginner, intermediate, advanced }

class LessonContentBlock {
  const LessonContentBlock({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.prompt,
    this.options = const [],
  });

  final String id;
  final LessonContentType type;
  final String title;
  final String body;
  final String? prompt;
  final List<String> options;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctOptionIndex,
    required this.explanation,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int correctOptionIndex;
  final String explanation;

  bool isCorrect(int selectedOptionIndex) {
    return selectedOptionIndex == correctOptionIndex;
  }
}

class LessonDefinition {
  const LessonDefinition({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.summary,
    required this.difficulty,
    required this.estimatedMinutes,
    required this.xpReward,
    required this.coinReward,
    required this.blocks,
    required this.quiz,
  });

  final String id;
  final String moduleId;
  final String title;
  final String summary;
  final LessonDifficulty difficulty;
  final int estimatedMinutes;
  final int xpReward;
  final int coinReward;
  final List<LessonContentBlock> blocks;
  final List<QuizQuestion> quiz;
}

class LessonProgress {
  const LessonProgress({
    required this.lessonId,
    required this.completedBlockIds,
    required this.quizScore,
    required this.isCompleted,
  });

  const LessonProgress.empty(this.lessonId)
    : completedBlockIds = const {},
      quizScore = 0,
      isCompleted = false;

  final String lessonId;
  final Set<String> completedBlockIds;
  final double quizScore;
  final bool isCompleted;

  double completionFor(LessonDefinition lesson) {
    final blockTotal = lesson.blocks.length;
    final quizWeight = lesson.quiz.isEmpty ? 0 : 1;
    final totalUnits = blockTotal + quizWeight;

    if (totalUnits == 0) {
      return isCompleted ? 1 : 0;
    }

    final completedUnits =
        completedBlockIds.length.clamp(0, blockTotal) +
        (quizScore > 0 ? quizScore : 0);
    return (completedUnits / totalUnits).clamp(0, 1);
  }
}

class LessonRecommendation {
  const LessonRecommendation({required this.lesson, required this.reason});

  final LessonDefinition lesson;
  final String reason;
}

class AdaptiveLearningEngine {
  const AdaptiveLearningEngine();

  LessonDifficulty nextDifficulty({
    required double recentQuizScore,
    required int streakDays,
  }) {
    if (recentQuizScore >= 0.85 && streakDays >= 3) {
      return LessonDifficulty.advanced;
    }
    if (recentQuizScore >= 0.6) {
      return LessonDifficulty.intermediate;
    }
    return LessonDifficulty.beginner;
  }

  LessonRecommendation recommend({
    required List<LessonDefinition> lessons,
    required Map<String, LessonProgress> progressByLessonId,
    required double recentQuizScore,
    required int streakDays,
  }) {
    final targetDifficulty = nextDifficulty(
      recentQuizScore: recentQuizScore,
      streakDays: streakDays,
    );
    final incomplete = lessons.where((lesson) {
      return !(progressByLessonId[lesson.id]?.isCompleted ?? false);
    }).toList();
    final exact = incomplete.where((lesson) {
      return lesson.difficulty == targetDifficulty;
    }).toList();
    final candidates = exact.isEmpty ? incomplete : exact;
    final lesson = candidates.isEmpty ? lessons.first : candidates.first;

    return LessonRecommendation(
      lesson: lesson,
      reason: switch (targetDifficulty) {
        LessonDifficulty.beginner =>
          'Build confidence with a quick foundation.',
        LessonDifficulty.intermediate =>
          'You are ready for a stronger challenge.',
        LessonDifficulty.advanced =>
          'Your streak and quiz score unlocked a harder lesson.',
      },
    );
  }
}

const learnEarnLevelProgression = LevelProgression([
  LevelDefinition(level: 1, title: 'Money Rookie', requiredXp: 0),
  LevelDefinition(level: 2, title: 'Smart Saver', requiredXp: 150),
  LevelDefinition(level: 3, title: 'Budget Builder', requiredXp: 350),
  LevelDefinition(level: 4, title: 'Beginner Investor', requiredXp: 650),
  LevelDefinition(level: 5, title: 'Money Mentor', requiredXp: 1000),
]);

const sampleMiniGames = [
  MiniGameDefinition(
    type: MiniGameType.savingChallenge,
    title: 'Saving Challenge',
    description: 'Catch coins and skip impulse buys before time runs out.',
    learningGoal: 'Practice saving before spending.',
    iconName: 'savings',
  ),
  MiniGameDefinition(
    type: MiniGameType.budgetSimulator,
    title: 'Budget Simulator',
    description: 'Buy needs, weigh wants, and keep money for savings.',
    learningGoal: 'Plan a balanced budget.',
    iconName: 'account_balance_wallet',
  ),
  MiniGameDefinition(
    type: MiniGameType.investmentSimulator,
    title: 'Investment Simulator',
    description: 'Allocate tokens and watch risk change your portfolio.',
    learningGoal: 'Understand risk and diversification.',
    iconName: 'trending_up',
  ),
];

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

const sampleLessons = [
  LessonDefinition(
    id: 'needs-vs-wants',
    moduleId: 'money-basics',
    title: 'Needs vs Wants',
    summary: 'Help a character choose what matters first.',
    difficulty: LessonDifficulty.beginner,
    estimatedMinutes: 5,
    xpReward: 25,
    coinReward: 6,
    blocks: [
      LessonContentBlock(
        id: 'story-1',
        type: LessonContentType.story,
        title: 'Mira at the Market',
        body:
            'Mira has Rs. 200. She needs lunch and wants a new sticker pack. Her goal is to save Rs. 50 today.',
      ),
      LessonContentBlock(
        id: 'flashcard-1',
        type: LessonContentType.flashcard,
        title: 'Need',
        body: 'A need is something important for health, safety, or school.',
      ),
      LessonContentBlock(
        id: 'choice-1',
        type: LessonContentType.interactive,
        title: 'Make the Choice',
        body:
            'Choose lunch first, then decide if the sticker pack still fits the budget.',
        prompt: 'What should Mira buy first?',
        options: ['Lunch', 'Sticker pack', 'Nothing'],
      ),
    ],
    quiz: [
      QuizQuestion(
        id: 'q1',
        prompt: 'Which item is most likely a need?',
        options: ['School notebook', 'Extra toy', 'Game skin'],
        correctOptionIndex: 0,
        explanation: 'A notebook supports schoolwork, so it is a need.',
      ),
    ],
  ),
  LessonDefinition(
    id: 'upi-safety',
    moduleId: 'smart-spending',
    title: 'UPI Safety Signals',
    summary: 'Spot safe and unsafe payment requests.',
    difficulty: LessonDifficulty.intermediate,
    estimatedMinutes: 6,
    xpReward: 30,
    coinReward: 8,
    blocks: [
      LessonContentBlock(
        id: 'story-1',
        type: LessonContentType.story,
        title: 'The Surprise Message',
        body:
            'A message says Kabir won a prize and must share a payment PIN. Kabir pauses and asks a parent.',
      ),
      LessonContentBlock(
        id: 'flashcard-1',
        type: LessonContentType.flashcard,
        title: 'Payment PIN',
        body:
            'A payment PIN is private. Never share it in chat, calls, or forms.',
      ),
      LessonContentBlock(
        id: 'choice-1',
        type: LessonContentType.interactive,
        title: 'Safety Check',
        body: 'A real payment app will not ask for your PIN to receive money.',
        prompt: 'What should Kabir do?',
        options: ['Share the PIN', 'Ask a parent', 'Forward the message'],
      ),
    ],
    quiz: [
      QuizQuestion(
        id: 'q1',
        prompt: 'What should you do if someone asks for a UPI PIN?',
        options: ['Share it fast', 'Keep it private', 'Post it online'],
        correctOptionIndex: 1,
        explanation: 'A UPI PIN should stay private.',
      ),
    ],
  ),
  LessonDefinition(
    id: 'saving-goals',
    moduleId: 'money-basics',
    title: 'Saving Goals',
    summary: 'Break a big goal into small weekly steps.',
    difficulty: LessonDifficulty.advanced,
    estimatedMinutes: 7,
    xpReward: 35,
    coinReward: 10,
    blocks: [
      LessonContentBlock(
        id: 'story-1',
        type: LessonContentType.story,
        title: 'The Cricket Bat Plan',
        body:
            'Anaya wants a Rs. 600 cricket bat. She decides how much to save every week.',
      ),
      LessonContentBlock(
        id: 'flashcard-1',
        type: LessonContentType.flashcard,
        title: 'Savings Target',
        body:
            'A savings target is the amount you plan to collect for a future goal.',
      ),
      LessonContentBlock(
        id: 'choice-1',
        type: LessonContentType.interactive,
        title: 'Weekly Step',
        body: 'Small repeatable savings make big goals easier.',
        prompt: 'How can Anaya reach Rs. 600 in 6 weeks?',
        options: ['Save Rs. 100/week', 'Save Rs. 10/week', 'Spend everything'],
      ),
    ],
    quiz: [
      QuizQuestion(
        id: 'q1',
        prompt: 'A good savings goal should be...',
        options: [
          'Clear and trackable',
          'Secret and random',
          'Always impossible',
        ],
        correctOptionIndex: 0,
        explanation: 'Clear goals are easier to track.',
      ),
    ],
  ),
];
