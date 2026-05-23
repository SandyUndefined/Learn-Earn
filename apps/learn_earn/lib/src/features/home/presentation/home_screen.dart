import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/data/auth_repository.dart';
import '../../gamification/data/gamification_repository.dart';
import '../../gamification/presentation/gamification_widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();
    _slide = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final snapshot = ref.watch(gamificationSnapshotProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              learnEarnProduct.name,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              authState.maybeWhen(
                data: (user) => user?.email ?? learnEarnProduct.tagline,
                orElse: () => learnEarnProduct.tagline,
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'AI tutor',
            onPressed: () => context.go('/ai-tutor'),
            icon: const Icon(Icons.psychology_outlined),
          ),
          IconButton(
            tooltip: 'Create child profile',
            onPressed: () => context.go('/child-profile'),
            icon: const Icon(Icons.face_outlined),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _slide,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(_slide),
          child: snapshot.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => _HomeContent(
              snapshot: sampleGamificationSnapshot,
              onClaimQuest: (_) {},
            ),
            data: (data) =>
                _HomeContent(snapshot: data, onClaimQuest: _claimQuest),
          ),
        ),
      ),
    );
  }

  Future<void> _claimQuest(DailyQuest quest) async {
    await ref.read(gamificationRepositoryProvider).completeDailyQuest(quest.id);
    ref.invalidate(gamificationSnapshotProvider);
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.snapshot, required this.onClaimQuest});

  final GamificationSnapshot snapshot;
  final ValueChanged<DailyQuest> onClaimQuest;

  @override
  Widget build(BuildContext context) {
    final quests = snapshot.dailyQuests.isEmpty
        ? sampleGamificationSnapshot.dailyQuests
        : snapshot.dailyQuests;
    final nextQuest = snapshot.dailyQuests.firstWhere(
      (quest) => !quest.isComplete,
      orElse: () => quests.first,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ProgressHeader(progress: snapshot.progress),
        const SizedBox(height: 16),
        Text(
          'Daily loop',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        DailyQuestCard(
          quest: nextQuest,
          onClaim: () => onClaimQuest(nextQuest),
        ),
        const SizedBox(height: 16),
        Text(
          'Learning path',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...learnEarnProduct.modules.map(_ModuleTile.new),
      ],
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile(this.module);

  final ProductModule module;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: const CircleAvatar(child: Icon(Icons.check)),
          title: Text(module.title),
          subtitle: Text(module.description),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        ),
      ),
    );
  }
}
