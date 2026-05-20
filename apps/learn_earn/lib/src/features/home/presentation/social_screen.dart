import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_page.dart';
import '../../gamification/data/gamification_repository.dart';

class SocialScreen extends ConsumerWidget {
  const SocialScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(gamificationSnapshotProvider);

    return AppPage(
      title: 'Social',
      actions: [
        IconButton(
          tooltip: 'Add friend',
          onPressed: () {},
          icon: const Icon(Icons.person_add_alt),
        ),
      ],
      child: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const SizedBox.shrink(),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Leaderboard',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final entry in data.leaderboard)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _LeaderboardTile(entry: entry),
              ),
            const SizedBox(height: 16),
            Text(
              'Friends',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final friend in data.friends)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _FriendTile(friend: friend),
              ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: entry.isCurrentUser
          ? LearnEarnPalette.sky.withValues(alpha: 0.18)
          : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: entry.rank == 1
              ? LearnEarnPalette.sunshine
              : LearnEarnPalette.ink.withValues(alpha: 0.08),
          foregroundColor: LearnEarnPalette.ink,
          child: Text('#${entry.rank}'),
        ),
        title: Text(entry.displayName),
        subtitle: Text('${entry.xp} XP'),
        trailing: entry.isCurrentUser ? const Icon(Icons.person_pin) : null,
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend});

  final FriendSummary friend;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_outline),
        title: Text(friend.displayName),
        subtitle: Text(
          friend.status == FriendStatus.accepted
              ? '${friend.streakDays} day streak'
              : 'Invite pending',
        ),
        trailing: Icon(
          friend.status == FriendStatus.accepted
              ? Icons.check_circle_outline
              : Icons.hourglass_empty,
        ),
      ),
    );
  }
}
