import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/ai_tutor_repository.dart';

class AiTutorScreen extends ConsumerStatefulWidget {
  const AiTutorScreen({super.key});

  @override
  ConsumerState<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends ConsumerState<AiTutorScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _tts = FlutterTts();
  final _localMessages = <AiTutorMessage>[];
  var _intent = AiTutorIntent.askQuestion;
  var _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('en-IN');
    _tts.setSpeechRate(0.46);
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(aiTutorHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Mentor'),
        actions: [
          IconButton(
            tooltip: 'Stop voice',
            onPressed: _tts.stop,
            icon: const Icon(Icons.volume_off_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _SafetyBanner(),
            _IntentSelector(
              selected: _intent,
              onChanged: (value) => setState(() => _intent = value),
            ),
            Expanded(
              child: history.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => _MessageList(
                  controller: _scrollController,
                  messages: _localMessages,
                  onSpeak: _speak,
                ),
                data: (messages) => _MessageList(
                  controller: _scrollController,
                  messages: [...messages, ..._localMessages],
                  onSpeak: _speak,
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            _Composer(
              controller: _controller,
              isSending: _isSending,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) {
      return;
    }

    final userMessage = AiTutorMessage(
      id: 'local-user-${DateTime.now().microsecondsSinceEpoch}',
      role: 'user',
      content: text,
      createdAt: DateTime.now(),
    );

    setState(() {
      _isSending = true;
      _error = null;
      _controller.clear();
      _localMessages.add(userMessage);
    });

    try {
      final reply = await ref
          .read(aiTutorRepositoryProvider)
          .sendMessage(message: text, intent: _intent);

      setState(() => _localMessages.add(reply.message));
      await _speak(reply.message.content);
      ref.invalidate(aiTutorHistoryProvider);
      _scrollToEnd();
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }
}

class _SafetyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LearnEarnPalette.sky.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Child-safe tutor: no PINs, OTPs, stock tips, crypto, gambling, or loan advice.',
            ),
          ),
        ],
      ),
    );
  }
}

class _IntentSelector extends StatelessWidget {
  const _IntentSelector({required this.selected, required this.onChanged});

  final AiTutorIntent selected;
  final ValueChanged<AiTutorIntent> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SegmentedButton<AiTutorIntent>(
        selected: {selected},
        onSelectionChanged: (selection) => onChanged(selection.first),
        segments: const [
          ButtonSegment(
            value: AiTutorIntent.askQuestion,
            icon: Icon(Icons.chat_bubble_outline),
            label: Text('Ask'),
          ),
          ButtonSegment(
            value: AiTutorIntent.explainConcept,
            icon: Icon(Icons.lightbulb_outline),
            label: Text('Explain'),
          ),
          ButtonSegment(
            value: AiTutorIntent.generateQuiz,
            icon: Icon(Icons.quiz_outlined),
            label: Text('Quiz'),
          ),
          ButtonSegment(
            value: AiTutorIntent.coaching,
            icon: Icon(Icons.favorite_outline),
            label: Text('Coach'),
          ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.controller,
    required this.messages,
    required this.onSpeak,
  });

  final ScrollController controller;
  final List<AiTutorMessage> messages;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return Align(
          alignment: message.isUser
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Card(
              color: message.isUser ? LearnEarnPalette.ink : Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.content,
                      style: TextStyle(
                        color: message.isUser
                            ? Colors.white
                            : LearnEarnPalette.ink,
                      ),
                    ),
                    if (!message.isUser) ...[
                      const SizedBox(height: 8),
                      IconButton(
                        tooltip: 'Speak',
                        onPressed: () => onSpeak(message.content),
                        icon: const Icon(Icons.volume_up_outlined),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Ask in English or Hinglish...',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Send',
            onPressed: isSending ? null : onSend,
            icon: isSending
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
