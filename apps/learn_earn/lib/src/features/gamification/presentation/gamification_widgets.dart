import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';

class ProgressHeader extends StatelessWidget {
  const ProgressHeader({required this.progress, super.key});

  final ProgressSnapshot progress;

  @override
  Widget build(BuildContext context) {
    final next = progress.levelProgress.next;

    return Card(
      color: LearnEarnPalette.ink,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              progress.currentLevel,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              next == null
                  ? 'Max level reached'
                  : '${(progress.levelProgress.progress * 100).round()}% to ${next.title}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress.levelProgress.progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(999),
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(LearnEarnPalette.sky),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ProgressStat(
                  color: LearnEarnPalette.sky,
                  icon: Icons.bolt,
                  label: 'XP',
                  value: '${progress.xp}',
                ),
                ProgressStat(
                  color: LearnEarnPalette.sunshine,
                  icon: Icons.monetization_on_outlined,
                  label: 'Coins',
                  value: '${progress.coins}',
                ),
                ProgressStat(
                  color: LearnEarnPalette.emerald,
                  icon: Icons.local_fire_department_outlined,
                  label: 'Streak',
                  value: '${progress.streakDays}d',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressStat extends StatelessWidget {
  const ProgressStat({
    required this.color,
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  final Color color;
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color,
            foregroundColor: LearnEarnPalette.ink,
            radius: 18,
            child: Icon(icon, size: 18),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DailyQuestCard extends StatelessWidget {
  const DailyQuestCard({required this.quest, required this.onClaim, super.key});

  final DailyQuest quest;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_questIcon(quest.type), color: LearnEarnPalette.grape),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    quest.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (quest.isComplete)
                  const Icon(
                    Icons.check_circle,
                    color: LearnEarnPalette.emerald,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(quest.description),
            const SizedBox(height: 12),
            Row(
              children: [
                Chip(
                  avatar: const Icon(Icons.bolt, size: 18),
                  label: Text('+${quest.reward.xp} XP'),
                ),
                const SizedBox(width: 8),
                Chip(
                  avatar: const Icon(Icons.monetization_on_outlined, size: 18),
                  label: Text('+${quest.reward.coins} coins'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: quest.isComplete ? null : onClaim,
                  child: Text(quest.isComplete ? 'Done' : 'Claim'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _questIcon(DailyQuestType type) {
    return switch (type) {
      DailyQuestType.lesson => Icons.auto_stories_outlined,
      DailyQuestType.quiz => Icons.quiz_outlined,
      DailyQuestType.game => Icons.sports_esports_outlined,
      DailyQuestType.safety => Icons.shield_outlined,
    };
  }
}

class AchievementTile extends StatelessWidget {
  const AchievementTile({required this.achievement, super.key});

  final AchievementDefinition achievement;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: achievement.isUnlocked
              ? LearnEarnPalette.sunshine
              : LearnEarnPalette.ink.withValues(alpha: 0.08),
          foregroundColor: LearnEarnPalette.ink,
          child: Icon(_achievementIcon(achievement.iconName)),
        ),
        title: Text(achievement.title),
        subtitle: Text(achievement.description),
        trailing: Icon(
          achievement.isUnlocked ? Icons.lock_open : Icons.lock_outline,
        ),
      ),
    );
  }

  IconData _achievementIcon(String iconName) {
    return switch (iconName) {
      'bolt' => Icons.bolt,
      'savings' => Icons.savings_outlined,
      'local_fire_department' => Icons.local_fire_department_outlined,
      _ => Icons.workspace_premium_outlined,
    };
  }
}

class UnlockableTile extends StatelessWidget {
  const UnlockableTile({required this.unlockable, super.key});

  final UnlockableItem unlockable;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          unlockable.isUnlocked
              ? Icons.inventory_2_outlined
              : Icons.lock_outline,
        ),
        title: Text(unlockable.title),
        subtitle: Text(unlockable.description),
        trailing: Text('L${unlockable.requiredLevel}'),
      ),
    );
  }
}
