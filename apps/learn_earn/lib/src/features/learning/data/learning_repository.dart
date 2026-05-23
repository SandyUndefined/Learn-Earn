import 'package:app_core/app_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../gamification/data/gamification_repository.dart';

final learningRepositoryProvider = Provider<LearningRepository>((ref) {
  return LearningRepository(ref.watch(supabaseClientProvider));
});

final learningCatalogProvider = FutureProvider<LearningCatalog>((ref) async {
  final repository = ref.watch(learningRepositoryProvider);
  final gamification = await ref.watch(gamificationSnapshotProvider.future);
  return repository.loadCatalog(streakDays: gamification.progress.streakDays);
});

class LearningCatalog {
  const LearningCatalog({
    required this.lessons,
    required this.progressByLessonId,
    required this.recommendation,
  });

  final List<LessonDefinition> lessons;
  final Map<String, LessonProgress> progressByLessonId;
  final LessonRecommendation recommendation;

  LessonDefinition lessonById(String id) {
    return lessons.firstWhere(
      (lesson) => lesson.id == id,
      orElse: () => lessons.first,
    );
  }
}

class LearningRepository {
  LearningRepository(this._client);

  final SupabaseClient? _client;

  Future<LearningCatalog> loadCatalog({int streakDays = 0}) async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;

    if (client == null || userId == null) {
      return _sampleCatalog(streakDays: streakDays);
    }

    try {
      final results = await Future.wait([
        client
            .from('lessons')
            .select(
              'id, slug, title, module, summary, difficulty, estimated_minutes, xp_reward, coin_reward, content',
            )
            .eq('is_published', true)
            .order('sort_order'),
        client
            .from('quizzes')
            .select('id, lesson_id, prompt, options')
            .eq('is_active', true),
        client.from('lesson_progress').select().eq('user_id', userId),
      ]);

      final lessons = _lessons(results[0], results[1]);
      final progress = _progress(results[2]);
      final recentScore = progress.values.isEmpty
          ? 0.7
          : progress.values
                    .map((item) => item.quizScore)
                    .reduce((a, b) => a + b) /
                progress.length;
      final recommendation = const AdaptiveLearningEngine().recommend(
        lessons: lessons.isEmpty ? sampleLessons : lessons,
        progressByLessonId: progress,
        recentQuizScore: recentScore,
        streakDays: streakDays,
      );

      return LearningCatalog(
        lessons: lessons.isEmpty ? sampleLessons : lessons,
        progressByLessonId: progress,
        recommendation: recommendation,
      );
    } catch (_) {
      return _sampleCatalog(streakDays: streakDays);
    }
  }

  Future<RewardBundle> completeLesson({
    required LessonDefinition lesson,
    required double quizScore,
  }) async {
    final client = _client;

    if (client == null) {
      return RewardBundle(
        xp: lesson.xpReward,
        coins: lesson.coinReward,
        reason: 'Lesson complete',
      );
    }

    try {
      final response = await client.functions.invoke(
        'complete-lesson',
        body: {
          'lessonId': lesson.id,
          'quizScore': quizScore,
          'completedBlockIds': lesson.blocks.map((block) => block.id).toList(),
        },
      );

      final data = response.data;
      if (data is Map && data['reward'] is Map) {
        final reward = data['reward'] as Map;
        return RewardBundle(
          xp: _asInt(reward['xp']),
          coins: _asInt(reward['coins']),
          reason: '${reward['reason'] ?? 'Lesson complete'}',
        );
      }
    } catch (_) {
      // Keep lessons usable offline; server progress sync will be added later.
    }

    return RewardBundle(
      xp: lesson.xpReward,
      coins: lesson.coinReward,
      reason: 'Lesson complete',
    );
  }

  LearningCatalog _sampleCatalog({int streakDays = 0}) {
    final progress = {
      'needs-vs-wants': const LessonProgress(
        lessonId: 'needs-vs-wants',
        completedBlockIds: {'story-1', 'flashcard-1'},
        quizScore: 0,
        isCompleted: false,
      ),
    };
    return LearningCatalog(
      lessons: sampleLessons,
      progressByLessonId: progress,
      recommendation: const AdaptiveLearningEngine().recommend(
        lessons: sampleLessons,
        progressByLessonId: progress,
        recentQuizScore: 0.72,
        streakDays: streakDays,
      ),
    );
  }

  List<LessonDefinition> _lessons(Object? rows, Object? quizRows) {
    final quizzesByLesson = <String, List<QuizQuestion>>{};
    for (final item in _asList(quizRows)) {
      final row = _asMap(item);
      final lessonId = '${row['lesson_id']}';
      quizzesByLesson.putIfAbsent(lessonId, () => []).add(_quiz(row));
    }

    return _asList(rows).map((item) {
      final row = _asMap(item);
      final id = '${row['id']}';
      return LessonDefinition(
        id: id,
        moduleId: '${row['module'] ?? 'money-basics'}',
        title: '${row['title'] ?? 'Lesson'}',
        summary: '${row['summary'] ?? ''}',
        difficulty: LessonDifficulty.values.firstWhere(
          (difficulty) => difficulty.name == row['difficulty'],
          orElse: () => LessonDifficulty.beginner,
        ),
        estimatedMinutes: _asInt(row['estimated_minutes'], fallback: 5),
        xpReward: _asInt(row['xp_reward'], fallback: 25),
        coinReward: _asInt(row['coin_reward'], fallback: 6),
        blocks: _blocks(row['content']),
        quiz: quizzesByLesson[id] ?? const [],
      );
    }).toList();
  }

  List<LessonContentBlock> _blocks(Object? content) {
    final map = _asMap(content);
    final blocks = _asList(map['blocks']);

    return blocks.map((item) {
      final row = _asMap(item);
      return LessonContentBlock(
        id: '${row['id']}',
        type: LessonContentType.values.firstWhere(
          (type) => type.name == row['type'],
          orElse: () => LessonContentType.story,
        ),
        title: '${row['title'] ?? ''}',
        body: '${row['body'] ?? ''}',
        prompt: row['prompt']?.toString(),
        options: _asList(row['options']).map((value) => '$value').toList(),
      );
    }).toList();
  }

  QuizQuestion _quiz(Map<String, dynamic> row) {
    final options = _asList(row['options']);
    return QuizQuestion(
      id: '${row['id']}',
      prompt: '${row['prompt'] ?? ''}',
      options: options.map((option) {
        final optionMap = _asMap(option);
        if (optionMap.isEmpty) {
          return '$option';
        }
        return '${optionMap['label'] ?? optionMap['text'] ?? option}';
      }).toList(),
      correctOptionIndex: 0,
      explanation: '',
    );
  }

  Map<String, LessonProgress> _progress(Object? rows) {
    return {
      for (final item in _asList(rows))
        '${_asMap(item)['lesson_id']}': LessonProgress(
          lessonId: '${_asMap(item)['lesson_id']}',
          completedBlockIds: _asList(
            _asMap(item)['completed_block_ids'],
          ).map((value) => '$value').toSet(),
          quizScore: _asDouble(_asMap(item)['quiz_score']),
          isCompleted: _asMap(item)['completed_at'] != null,
        ),
    };
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  return {};
}

List<Object?> _asList(Object? value) {
  if (value is List) {
    return value.cast<Object?>();
  }
  return const [];
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.round();
  }
  return int.tryParse('$value') ?? fallback;
}

double _asDouble(Object? value) {
  if (value is double) {
    return value;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse('$value') ?? 0;
}
