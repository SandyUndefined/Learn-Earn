import 'package:flutter/material.dart';

import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/empty_state.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppPage(
      title: 'Rewards',
      child: EmptyState(
        icon: Icons.workspace_premium_outlined,
        title: 'No badges yet',
        message:
            'Completed lessons, quizzes, streaks, and games will unlock badges here.',
      ),
    );
  }
}
