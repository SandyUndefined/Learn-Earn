import 'package:app_ui/app_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light theme exposes Learn&Earn brand colors', () {
    final theme = LearnEarnTheme.light();

    expect(theme.colorScheme.primary, LearnEarnPalette.emerald);
    expect(theme.colorScheme.secondary, LearnEarnPalette.sky);
    expect(theme.scaffoldBackgroundColor, LearnEarnPalette.cloud);
  });
}
