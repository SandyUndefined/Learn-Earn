import 'package:app_ui/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/app_analytics.dart';
import '../../auth/data/auth_repository.dart';

class ChildProfileScreen extends ConsumerStatefulWidget {
  const ChildProfileScreen({super.key});

  @override
  ConsumerState<ChildProfileScreen> createState() => _ChildProfileScreenState();
}

class _ChildProfileScreenState extends ConsumerState<ChildProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  var _avatarKey = AvatarOption.options.first.key;
  var _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Child profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Choose a learner name and avatar.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Enter at least 2 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Avatar',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              AvatarSelection(
                selectedKey: _avatarKey,
                onSelected: (value) => setState(() => _avatarKey = value),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: const Text('Save profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .saveChildProfile(
            displayName: _nameController.text.trim(),
            avatarKey: _avatarKey,
          );
      await ref.read(appAnalyticsProvider).track('child_profile_created');

      if (mounted) {
        context.go('/home');
      }
    } catch (error) {
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }
}

class AvatarSelection extends StatelessWidget {
  const AvatarSelection({
    required this.selectedKey,
    required this.onSelected,
    super.key,
  });

  final String selectedKey;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final option in AvatarOption.options)
          _AvatarTile(
            option: option,
            isSelected: option.key == selectedKey,
            onTap: () => onSelected(option.key),
          ),
      ],
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  final AvatarOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            width: isSelected ? 2 : 1,
            color: isSelected
                ? LearnEarnPalette.emerald
                : LearnEarnPalette.ink.withValues(alpha: 0.12),
          ),
          color: Colors.white,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: option.color,
              foregroundColor: LearnEarnPalette.ink,
              child: Icon(option.icon),
            ),
            const SizedBox(height: 8),
            Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class AvatarOption {
  const AvatarOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final IconData icon;
  final Color color;

  static const options = [
    AvatarOption(
      key: 'spark',
      label: 'Spark',
      icon: Icons.bolt,
      color: LearnEarnPalette.sunshine,
    ),
    AvatarOption(
      key: 'pilot',
      label: 'Pilot',
      icon: Icons.rocket_launch_outlined,
      color: LearnEarnPalette.sky,
    ),
    AvatarOption(
      key: 'sage',
      label: 'Sage',
      icon: Icons.psychology_outlined,
      color: LearnEarnPalette.grape,
    ),
    AvatarOption(
      key: 'mint',
      label: 'Mint',
      icon: Icons.spa_outlined,
      color: LearnEarnPalette.emerald,
    ),
    AvatarOption(
      key: 'shield',
      label: 'Shield',
      icon: Icons.shield_outlined,
      color: LearnEarnPalette.sky,
    ),
    AvatarOption(
      key: 'star',
      label: 'Star',
      icon: Icons.star_outline,
      color: LearnEarnPalette.sunshine,
    ),
  ];
}
