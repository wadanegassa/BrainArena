import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme.dart';
import 'data/providers.dart';
import 'data/settings.dart';
import 'features/courts/courts_screen.dart';
import 'features/home_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/history_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/today/today_screen.dart';
import 'games/registry.dart';
import 'games/shell/game_host.dart';
import 'progress/play_record.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  final router = GoRouter(
    navigatorKey: root,
    initialLocation: '/',
    redirect: (_, state) {
      final onboarded = ref.read(settingsProvider).onboarded;
      final welcoming = state.matchedLocation == '/welcome';
      if (!onboarded) return welcoming ? null : '/welcome';
      return welcoming ? '/' : null;
    },
    // Unknown links land on Today rather than on an error page.
    onException: (_, _, router) => router.go('/'),
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const TodayScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/courts', builder: (_, _) => const CourtsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/you', builder: (_, _) => const ProfileScreen()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/play/:id',
        parentNavigatorKey: root,
        redirect: (_, s) =>
            gameById(s.pathParameters['id']) == null ? '/' : null,
        pageBuilder: (context, s) {
          final query = s.uri.queryParameters;
          return CustomTransitionPage(
            key: s.pageKey,
            transitionDuration: context.motion(380),
            reverseTransitionDuration: context.motion(260),
            transitionsBuilder: (_, animation, _, child) => FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
              child: child,
            ),
            child: GameHost(
              // A different game is a different host, never a reused one.
              key: ValueKey(s.uri),
              game: gameById(s.pathParameters['id'])!,
              day: Day.tryParse(query['day']),
              heroTag: query['from'],
            ),
          );
        },
      ),
      GoRoute(
        path: '/history',
        parentNavigatorKey: root,
        builder: (_, _) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: root,
        builder: (_, _) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class BrainArenaApp extends ConsumerStatefulWidget {
  const BrainArenaApp({super.key});

  @override
  ConsumerState<BrainArenaApp> createState() => _BrainArenaAppState();
}

class _BrainArenaAppState extends ConsumerState<BrainArenaApp> {
  @override
  void initState() {
    super.initState();
    ref
        .read(repositoryProvider)
        .dropStaleSaves(ref.read(todayProvider))
        .catchError((Object e) => debugPrint('Cleaning saves failed: $e'));
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'BrainArena',
    debugShowCheckedModeBanner: false,
    theme: arenaTheme(Brightness.light),
    darkTheme: arenaTheme(Brightness.dark),
    themeMode: ref.watch(settingsProvider.select((s) => s.theme)),
    routerConfig: ref.watch(routerProvider),
    builder: (context, child) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      return AnnotatedRegion(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              // The page's own colour; transparent gets a grey scrim on
              // phones with navigation buttons.
              systemNavigationBarColor: context.arena.ground,
              systemNavigationBarContrastEnforced: false,
              systemNavigationBarIconBrightness: dark
                  ? Brightness.light
                  : Brightness.dark,
            ),
        child: child!,
      );
    },
  );
}
