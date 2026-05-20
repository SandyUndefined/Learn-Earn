import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';

import '../../../shared/widgets/app_page.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Learn',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final module in learnEarnProduct.modules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(module.title),
                  subtitle: Text(module.description),
                  trailing: const Icon(Icons.lock_open_outlined),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
