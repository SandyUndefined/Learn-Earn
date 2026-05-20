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
    const progress = ProgressSnapshot.initial();

    expect(progress.xp, greaterThan(0));
    expect(progress.coins, greaterThan(0));
    expect(progress.streakDays, greaterThan(0));
    expect(progress.currentLevel, isNotEmpty);
  });
}
