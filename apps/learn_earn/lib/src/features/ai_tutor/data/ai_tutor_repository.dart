import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';

final aiTutorRepositoryProvider = Provider<AiTutorRepository>((ref) {
  return AiTutorRepository(ref.watch(supabaseClientProvider));
});

final aiTutorHistoryProvider = FutureProvider<List<AiTutorMessage>>((ref) {
  return ref.watch(aiTutorRepositoryProvider).loadLatestMessages();
});

enum AiTutorIntent { askQuestion, explainConcept, generateQuiz, coaching }

class AiTutorMessage {
  const AiTutorMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';
}

class AiTutorReply {
  const AiTutorReply({
    required this.sessionId,
    required this.message,
    required this.safetyFlags,
  });

  final String sessionId;
  final AiTutorMessage message;
  final List<String> safetyFlags;
}

class AiTutorRepository {
  AiTutorRepository(this._client);

  final SupabaseClient? _client;
  String? _activeSessionId;

  Future<List<AiTutorMessage>> loadLatestMessages() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;

    if (client == null || userId == null) {
      return _sampleMessages;
    }

    try {
      final sessions = await client
          .from('ai_tutor_sessions')
          .select('id')
          .eq('user_id', userId)
          .order('updated_at', ascending: false)
          .limit(1);

      if (sessions.isEmpty) {
        return _sampleMessages;
      }

      final session = Map<String, dynamic>.from(sessions.first as Map);
      _activeSessionId = '${session['id']}';

      final rows = await client
          .from('ai_tutor_messages')
          .select('id, role, content, created_at')
          .eq('session_id', _activeSessionId!)
          .order('created_at')
          .limit(40);

      return _messagesFromRows(rows);
    } catch (_) {
      return _sampleMessages;
    }
  }

  Future<AiTutorReply> sendMessage({
    required String message,
    required AiTutorIntent intent,
  }) async {
    final client = _client;

    if (client == null) {
      return AiTutorReply(
        sessionId: 'local',
        message: AiTutorMessage(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          role: 'assistant',
          content: _fallbackReply(intent),
          createdAt: DateTime.now(),
        ),
        safetyFlags: const [],
      );
    }

    try {
      final response = await client.functions.invoke(
        'ai-tutor',
        body: {
          'message': message,
          'intent': _wireIntent(intent),
          if (_activeSessionId != null) 'sessionId': _activeSessionId,
        },
      );

      final data = response.data;
      if (data is! Map) {
        throw const AuthException('AI tutor returned an invalid response.');
      }

      _activeSessionId = '${data['sessionId']}';
      final messageMap = Map<String, dynamic>.from(data['message'] as Map);

      return AiTutorReply(
        sessionId: _activeSessionId!,
        message: _messageFromRow(messageMap, roleFallback: 'assistant'),
        safetyFlags: _asList(
          data['safetyFlags'],
        ).map((item) => '$item').toList(),
      );
    } catch (_) {
      return AiTutorReply(
        sessionId: 'local',
        message: AiTutorMessage(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          role: 'assistant',
          content: _fallbackReply(intent),
          createdAt: DateTime.now(),
        ),
        safetyFlags: const ['offline_fallback'],
      );
    }
  }

  List<AiTutorMessage> _messagesFromRows(Object? rows) {
    if (rows is! List) {
      return _sampleMessages;
    }

    return rows.map((row) {
      return _messageFromRow(Map<String, dynamic>.from(row as Map));
    }).toList();
  }

  AiTutorMessage _messageFromRow(
    Map<String, dynamic> row, {
    String roleFallback = 'assistant',
  }) {
    return AiTutorMessage(
      id: '${row['id']}',
      role: '${row['role'] ?? roleFallback}',
      content: '${row['content'] ?? ''}',
      createdAt: DateTime.tryParse('${row['created_at']}') ?? DateTime.now(),
    );
  }

  String _wireIntent(AiTutorIntent intent) {
    return switch (intent) {
      AiTutorIntent.askQuestion => 'ask_question',
      AiTutorIntent.explainConcept => 'explain_concept',
      AiTutorIntent.generateQuiz => 'generate_quiz',
      AiTutorIntent.coaching => 'coaching',
    };
  }

  String _fallbackReply(AiTutorIntent intent) {
    return switch (intent) {
      AiTutorIntent.askQuestion =>
        'I can help in English + Hinglish. Ask about saving, budgeting, needs vs wants, or scam safety.',
      AiTutorIntent.explainConcept =>
        'Simple idea: pehle needs, phir savings, then wants if budget allows.',
      AiTutorIntent.generateQuiz =>
        'Quiz: Riya has Rs. 100. Notebook costs Rs. 60 and stickers cost Rs. 50. What should she buy first? Answer: Notebook.',
      AiTutorIntent.coaching =>
        'Small steps win. Aaj one smart money choice karo and keep your streak going.',
    };
  }
}

List<Object?> _asList(Object? value) {
  if (value is List) {
    return value.cast<Object?>();
  }
  return const [];
}

final _sampleMessages = [
  AiTutorMessage(
    id: 'welcome',
    role: 'assistant',
    content:
        'Hi, I am Money Mentor. Ask me about saving, budgeting, needs vs wants, or digital payment safety. Hinglish bhi chalegi.',
    createdAt: DateTime(2026),
  ),
];
