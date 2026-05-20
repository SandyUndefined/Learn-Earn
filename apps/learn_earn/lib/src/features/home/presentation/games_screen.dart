import 'package:flutter/material.dart';

import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/empty_state.dart';

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppPage(
      title: 'Games',
      child: EmptyState(
        icon: Icons.sports_esports_outlined,
        title: 'Mini-games are ready for content',
        message:
            'Game sessions will post scores to the backend reward engine in the next implementation slice.',
      ),
    );
  }
}
