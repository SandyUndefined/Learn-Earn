import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_page.dart';
import '../../gamification/data/gamification_repository.dart';
import '../../gamification/presentation/gamification_widgets.dart';

class RewardsScreen extends ConsumerWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(gamificationSnapshotProvider);

    return AppPage(
      title: 'Rewards',
      child: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const SizedBox.shrink(),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ProgressHeader(progress: data.progress),
            const SizedBox(height: 16),
            Text(
              'Achievements',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final achievement in data.achievements)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AchievementTile(achievement: achievement),
              ),
            const SizedBox(height: 8),
            Text(
              'Unlockables',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final unlockable in data.unlockables)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: UnlockableTile(unlockable: unlockable),
              ),
          ],
        ),
      ),
    );
  }
}
