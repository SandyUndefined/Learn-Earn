import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import '../config/app_config.dart';

final appAnalyticsProvider = Provider<AppAnalytics>(
  (ref) => AppAnalytics(ref.watch(appConfigProvider)),
);

class AppAnalytics {
  AppAnalytics(this._config);

  final AppConfig _config;
  var _firebaseReady = false;
  var _postHogReady = false;

  Future<void> initialize() async {
    if (_config.enableFirebase) {
      try {
        await Firebase.initializeApp();
        _firebaseReady = true;
      } catch (error) {
        debugPrint(
          'Firebase disabled until native options are configured: $error',
        );
      }
    }

    if (_config.hasPostHog) {
      final postHogConfig = PostHogConfig(_config.postHogProjectToken)
        ..host = _config.postHogHost
        ..captureApplicationLifecycleEvents = true
        ..personProfiles = PostHogPersonProfiles.identifiedOnly;

      await Posthog().setup(postHogConfig);
      _postHogReady = true;
    }
  }

  Future<void> identify(String userId, {String? role}) async {
    if (_firebaseReady) {
      await FirebaseAnalytics.instance.setUserId(id: userId);
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.setUserIdentifier(userId);
      }
    }

    if (_postHogReady) {
      await Posthog().identify(
        userId: userId,
        userProperties: role == null ? null : {'role': role},
      );
    }
  }

  Future<void> track(String name, {Map<String, Object>? properties}) async {
    if (_firebaseReady) {
      await FirebaseAnalytics.instance.logEvent(
        name: _firebaseSafeName(name),
        parameters: properties,
      );
    }

    if (_postHogReady) {
      await Posthog().capture(eventName: name, properties: properties);
    }
  }

  Future<void> screenView(String name) async {
    if (_firebaseReady) {
      await FirebaseAnalytics.instance.logScreenView(screenName: name);
    }

    if (_postHogReady) {
      await Posthog().screen(screenName: name);
    }
  }

  Future<void> recordFlutterError(FlutterErrorDetails details) {
    return recordError(
      details.exception,
      details.stack,
      fatal: true,
      reason: details.context?.toDescription(),
    );
  }

  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) async {
    if (_firebaseReady && !kIsWeb) {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        fatal: fatal,
        reason: reason,
      );
    }

    if (_postHogReady) {
      final properties = <String, Object>{
        'message': error.toString(),
        'fatal': fatal,
      };
      if (reason != null) {
        properties['reason'] = reason;
      }

      await Posthog().capture(eventName: 'app_error', properties: properties);
    }
  }

  String _firebaseSafeName(String name) {
    final sanitized = name
        .toLowerCase()
        .replaceAll(RegExp('[^a-z0-9_]'), '_')
        .replaceAll(RegExp('_+'), '_');

    return sanitized.length > 40 ? sanitized.substring(0, 40) : sanitized;
  }
}

class AnalyticsRouteObserver extends NavigatorObserver {
  AnalyticsRouteObserver(this._analytics);

  final AppAnalytics _analytics;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _record(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) {
      _record(newRoute);
    }
  }

  void _record(Route<dynamic> route) {
    final name = route.settings.name;

    if (name != null && name.isNotEmpty) {
      _analytics.screenView(name);
    }
  }
}
