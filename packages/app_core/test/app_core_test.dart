import 'package:app_core/app_core.dart';
import 'package:test/test.dart';

void main() {
  test('defines MVP product modules from the PRD', () {
    expect(learnEarnProduct.name, 'Learn&Earn');
    expect(learnEarnProduct.targetAudience, contains('9-13'));
    expect(
      learnEarnProduct.modules.map((module) => module.id),
      containsAll(['money-basics', 'smart-spending', 'beginner-investor']),
    );
  });

  test('initial progress has game loop signals', () {
    final progress = ProgressSnapshot.initial();

    expect(progress.xp, greaterThan(0));
    expect(progress.coins, greaterThan(0));
    expect(progress.streakDays, greaterThan(0));
    expect(progress.currentLevel, isNotEmpty);
  });

  test('xp engine applies activity rewards and streak bonus', () {
    const engine = XpEngine();

    final reward = engine.calculate(
      activityType: XpActivityType.dailyQuest,
      streakDays: 5,
    );

    expect(reward.xp, greaterThan(30));
    expect(reward.coins, 8);
  });

  test('level progression reports current and next level', () {
    final progress = learnEarnLevelProgression.progressFor(420);

    expect(progress.current.title, 'Budget Builder');
    expect(progress.next?.title, 'Beginner Investor');
    expect(progress.progress, greaterThan(0));
  });

  test('sample gamification snapshot completes the loop', () {
    expect(sampleGamificationSnapshot.dailyQuests, hasLength(3));
    expect(sampleGamificationSnapshot.achievements, isNotEmpty);
    expect(sampleGamificationSnapshot.unlockables, isNotEmpty);
    expect(sampleGamificationSnapshot.leaderboard, isNotEmpty);
    expect(sampleGamificationSnapshot.friends, isNotEmpty);
  });
}
