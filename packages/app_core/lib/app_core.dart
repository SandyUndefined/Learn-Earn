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

class ProgressSnapshot {
  const ProgressSnapshot({
    required this.xp,
    required this.coins,
    required this.streakDays,
    required this.currentLevel,
  });

  const ProgressSnapshot.initial()
    : xp = 420,
      coins = 180,
      streakDays = 5,
      currentLevel = 'Beginner Investor';

  final int xp;
  final int coins;
  final int streakDays;
  final String currentLevel;
}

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
