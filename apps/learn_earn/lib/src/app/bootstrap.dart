import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/analytics/app_analytics.dart';
import '../core/config/app_config.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  final analytics = AppAnalytics(config);

  await analytics.initialize();

  if (config.hasSupabase) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      anonKey: config.supabaseAnonKey,
    );
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    unawaited(analytics.recordFlutterError(details));
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    unawaited(analytics.recordError(error, stackTrace, fatal: true));
    return true;
  };

  runZonedGuarded(
    () => runApp(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          appAnalyticsProvider.overrideWithValue(analytics),
        ],
        child: const LearnEarnApp(),
      ),
    ),
    (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Uncaught app error: $error');
      }
      unawaited(analytics.recordError(error, stackTrace, fatal: true));
    },
  );
}
