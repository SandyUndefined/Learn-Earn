import 'package:flutter_riverpod/flutter_riverpod.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.empty());

class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.postHogProjectToken,
    required this.postHogHost,
    required this.enableFirebase,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      postHogProjectToken: String.fromEnvironment('POSTHOG_PROJECT_TOKEN'),
      postHogHost: String.fromEnvironment(
        'POSTHOG_HOST',
        defaultValue: 'https://us.i.posthog.com',
      ),
      enableFirebase: bool.fromEnvironment(
        'ENABLE_FIREBASE',
        defaultValue: false,
      ),
    );
  }

  factory AppConfig.empty() {
    return const AppConfig(
      supabaseUrl: '',
      supabaseAnonKey: '',
      postHogProjectToken: '',
      postHogHost: 'https://us.i.posthog.com',
      enableFirebase: false,
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String postHogProjectToken;
  final String postHogHost;
  final bool enableFirebase;

  bool get hasSupabase =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  bool get hasPostHog => postHogProjectToken.trim().isNotEmpty;
}
