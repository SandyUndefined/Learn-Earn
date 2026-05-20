import 'package:app_core/app_core.dart';
import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/learning_repository.dart';

class LessonPlayerScreen extends ConsumerStatefulWidget {
  const LessonPlayerScreen({required this.lessonId, super.key});

  final String lessonId;

  @override
  ConsumerState<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<LessonPlayerScreen> {
  var _stepIndex = 0;
  final _selectedQuizOption = <String, int>{};
  var _isCompleting = false;
  RewardBundle? _reward;

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(learningCatalogProvider);

    return catalog.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(error.toString())),
      ),
      data: (catalog) {
        final lesson = catalog.lessonById(widget.lessonId);
        final steps = <Widget>[
          for (final block in lesson.blocks) _BlockStep(block: block),
          for (final question in lesson.quiz)
            _QuizStep(
              question: question,
              selectedOption: _selectedQuizOption[question.id],
              onSelected: (value) {
                setState(() => _selectedQuizOption[question.id] = value);
              },
            ),
        ];
        final totalSteps = steps.length;
        final isLastStep = _stepIndex >= totalSteps - 1;

        return Scaffold(
          appBar: AppBar(
            title: Text(lesson.title),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4),
              child: LinearProgressIndicator(
                value: totalSteps == 0 ? 1 : (_stepIndex + 1) / totalSteps,
              ),
            ),
          ),
          body: SafeArea(
            child: _reward == null
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Chip(
                        avatar: const Icon(Icons.school_outlined, size: 18),
                        label: Text(
                          '${lesson.difficulty.name} • ${lesson.xpReward} XP',
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (steps.isNotEmpty) steps[_stepIndex],
                    ],
                  )
                : _CompletionState(
                    lesson: lesson,
                    reward: _reward!,
                    onContinue: () => context.go('/learn'),
                  ),
          ),
          bottomNavigationBar: _reward == null
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _stepIndex == 0
                                ? null
                                : () => setState(() => _stepIndex -= 1),
                            icon: const Icon(Icons.chevron_left),
                            label: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isCompleting
                                ? null
                                : isLastStep
                                ? () => _complete(lesson)
                                : () => setState(() => _stepIndex += 1),
                            icon: _isCompleting
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    isLastStep
                                        ? Icons.check
                                        : Icons.chevron_right,
                                  ),
                            label: Text(isLastStep ? 'Finish' : 'Next'),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Future<void> _complete(LessonDefinition lesson) async {
    final quizScore = _quizScore(lesson);
    setState(() => _isCompleting = true);

    final reward = await ref
        .read(learningRepositoryProvider)
        .completeLesson(lesson: lesson, quizScore: quizScore);
    ref.invalidate(learningCatalogProvider);

    if (mounted) {
      setState(() {
        _reward = reward;
        _isCompleting = false;
      });
    }
  }

  double _quizScore(LessonDefinition lesson) {
    if (lesson.quiz.isEmpty) {
      return 1;
    }

    final correct = lesson.quiz.where((question) {
      final selected = _selectedQuizOption[question.id];
      return selected != null && question.isCorrect(selected);
    }).length;

    return correct / lesson.quiz.length;
  }
}

class _BlockStep extends StatelessWidget {
  const _BlockStep({required this.block});

  final LessonContentBlock block;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, color: LearnEarnPalette.grape),
            const SizedBox(height: 12),
            Text(
              block.title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(block.body),
            if (block.prompt != null && block.options.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                block.prompt!,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final option in block.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () {},
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(option),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  IconData get _icon {
    return switch (block.type) {
      LessonContentType.story => Icons.auto_stories_outlined,
      LessonContentType.flashcard => Icons.style_outlined,
      LessonContentType.interactive => Icons.touch_app_outlined,
    };
  }
}

class _QuizStep extends StatelessWidget {
  const _QuizStep({
    required this.question,
    required this.selectedOption,
    required this.onSelected,
  });

  final QuizQuestion question;
  final int? selectedOption;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.quiz_outlined, color: LearnEarnPalette.sky),
            const SizedBox(height: 12),
            Text(
              question.prompt,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            for (var index = 0; index < question.options.length; index += 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onSelected(index),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selectedOption == index
                            ? LearnEarnPalette.emerald
                            : LearnEarnPalette.ink.withValues(alpha: 0.12),
                        width: selectedOption == index ? 2 : 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            selectedOption == index
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(question.options[index])),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (selectedOption != null) ...[
              const SizedBox(height: 8),
              Text(
                question.isCorrect(selectedOption!)
                    ? question.explanation
                    : 'Try again before finishing.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompletionState extends StatelessWidget {
  const _CompletionState({
    required this.lesson,
    required this.reward,
    required this.onContinue,
  });

  final LessonDefinition lesson;
  final RewardBundle reward;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: LearnEarnPalette.sunshine,
              foregroundColor: LearnEarnPalette.ink,
              child: Icon(Icons.workspace_premium_outlined, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              '${lesson.title} complete',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text('+${reward.xp} XP • +${reward.coins} coins'),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onContinue,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Back to lessons'),
            ),
          ],
        ),
      ),
    );
  }
}
