import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/app_page.dart';
import '../../learning/data/learning_repository.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(learningCatalogProvider);

    return AppPage(
      title: 'Learn',
      child: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const SizedBox.shrink(),
        data: (data) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _RecommendationCard(recommendation: data.recommendation),
            const SizedBox(height: 16),
            Text(
              'Lessons',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final lesson in data.lessons)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _LessonTile(
                  lesson: lesson,
                  progress:
                      data.progressByLessonId[lesson.id] ??
                      LessonProgress.empty(lesson.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.recommendation});

  final LessonRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: LearnEarnPalette.ink,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recommended next',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              recommendation.lesson.title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              recommendation.reason,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () =>
                  context.go('/lesson/${recommendation.lesson.id}'),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start lesson'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson, required this.progress});

  final LessonDefinition lesson;
  final LessonProgress progress;

  @override
  Widget build(BuildContext context) {
    final completion = progress.completionFor(lesson);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _difficultyColor(lesson.difficulty),
          foregroundColor: LearnEarnPalette.ink,
          child: Icon(_difficultyIcon(lesson.difficulty)),
        ),
        title: Text(lesson.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lesson.summary),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: completion),
          ],
        ),
        trailing: Text('${lesson.estimatedMinutes}m'),
        onTap: () => context.go('/lesson/${lesson.id}'),
      ),
    );
  }

  Color _difficultyColor(LessonDifficulty difficulty) {
    return switch (difficulty) {
      LessonDifficulty.beginner => LearnEarnPalette.emerald,
      LessonDifficulty.intermediate => LearnEarnPalette.sky,
      LessonDifficulty.advanced => LearnEarnPalette.sunshine,
    };
  }

  IconData _difficultyIcon(LessonDifficulty difficulty) {
    return switch (difficulty) {
      LessonDifficulty.beginner => Icons.looks_one_outlined,
      LessonDifficulty.intermediate => Icons.looks_two_outlined,
      LessonDifficulty.advanced => Icons.looks_3_outlined,
    };
  }
}
