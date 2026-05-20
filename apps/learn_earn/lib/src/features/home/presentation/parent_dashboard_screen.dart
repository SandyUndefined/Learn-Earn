import 'package:flutter/material.dart';

import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/empty_state.dart';

class ParentDashboardScreen extends StatelessWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Parent',
      actions: [
        IconButton(
          tooltip: 'Link child',
          onPressed: () {},
          icon: const Icon(Icons.add_link),
        ),
      ],
      child: const EmptyState(
        icon: Icons.family_restroom_outlined,
        title: 'No linked child yet',
        message:
            'After parental consent is granted, weekly insights and progress reports will appear here.',
      ),
    );
  }
}
