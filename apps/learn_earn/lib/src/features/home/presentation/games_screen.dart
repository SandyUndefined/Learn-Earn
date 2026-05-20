import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_page.dart';
import '../../gamification/data/gamification_repository.dart';
import '../../gamification/presentation/gamification_widgets.dart';

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(gamificationSnapshotProvider);

    return AppPage(
      title: 'Quests',
      child: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const SizedBox.shrink(),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${data.completedQuestCount}/${data.dailyQuests.length} completed today',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final quest in data.dailyQuests)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DailyQuestCard(
                  quest: quest,
                  onClaim: () async {
                    await ref
                        .read(gamificationRepositoryProvider)
                        .completeDailyQuest(quest.id);
                    ref.invalidate(gamificationSnapshotProvider);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
