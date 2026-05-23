import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/analytics/app_analytics.dart';
import '../features/ai_tutor/presentation/ai_tutor_screen.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/child_profile/presentation/child_profile_screen.dart';
import '../features/home/presentation/app_shell.dart';
import '../features/home/presentation/games_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/learn_screen.dart';
import '../features/home/presentation/rewards_screen.dart';
import '../features/home/presentation/social_screen.dart';
import '../features/games/presentation/game_player_screen.dart';
import '../features/learning/presentation/lesson_player_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/parent_onboarding/presentation/parent_onboarding_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorHomeKey = GlobalKey<NavigatorState>();
final _shellNavigatorLearnKey = GlobalKey<NavigatorState>();
final _shellNavigatorGamesKey = GlobalKey<NavigatorState>();
final _shellNavigatorRewardsKey = GlobalKey<NavigatorState>();
final _shellNavigatorSocialKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final analytics = ref.watch(appAnalyticsProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/onboarding',
    observers: [AnalyticsRouteObserver(analytics)],
    redirect: (context, state) {
      final auth = ref.read(authRepositoryProvider);
      final user = auth.currentUser;
      final location = state.matchedLocation;
      final isAuthRoute = location == '/login' || location == '/signup';

      if (user != null && isAuthRoute) {
        return '/home';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const AuthScreen(mode: AuthMode.login),
      ),
      GoRoute(
        path: '/signup',
        name: 'signup',
        builder: (context, state) => const AuthScreen(mode: AuthMode.signup),
      ),
      GoRoute(
        path: '/parent-onboarding',
        name: 'parent-onboarding',
        builder: (context, state) => const ParentOnboardingScreen(),
      ),
      GoRoute(
        path: '/child-profile',
        name: 'child-profile',
        builder: (context, state) => const ChildProfileScreen(),
      ),
      GoRoute(
        path: '/ai-tutor',
        name: 'ai-tutor',
        builder: (context, state) => const AiTutorScreen(),
      ),
      GoRoute(
        path: '/lesson/:lessonId',
        name: 'lesson-player',
        builder: (context, state) {
          return LessonPlayerScreen(
            lessonId: state.pathParameters['lessonId'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/game/:gameType',
        name: 'game-player',
        builder: (context, state) {
          final rawType = state.pathParameters['gameType'];
          final gameType = MiniGameType.values.firstWhere(
            (type) => type.name == rawType,
            orElse: () => MiniGameType.savingChallenge,
          );
          return GamePlayerScreen(gameType: gameType);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            navigatorKey: _shellNavigatorHomeKey,
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorLearnKey,
            routes: [
              GoRoute(
                path: '/learn',
                name: 'learn',
                builder: (context, state) => const LearnScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorGamesKey,
            routes: [
              GoRoute(
                path: '/games',
                name: 'games',
                builder: (context, state) => const GamesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorRewardsKey,
            routes: [
              GoRoute(
                path: '/rewards',
                name: 'rewards',
                builder: (context, state) => const RewardsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _shellNavigatorSocialKey,
            routes: [
              GoRoute(
                path: '/social',
                name: 'social',
                builder: (context, state) => const SocialScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
