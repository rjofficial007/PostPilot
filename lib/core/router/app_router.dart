import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/brand_voice/presentation/brand_voice_screen.dart';
import '../../features/calendar/presentation/calendar_screen.dart';
import '../../features/generate/domain/entities/generation.dart';
import '../../features/generate/presentation/generate_screen.dart';
import '../../features/generate/presentation/result_screen.dart';
import '../../features/history/presentation/history_screen.dart';
import '../../features/repurpose/presentation/repurpose_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../widgets/app_shell.dart';
import '../widgets/splash_page.dart';

/// Route paths (string constants so navigation helpers stay type-safe).
abstract final class Routes {
  static const splash = '/';
  static const signIn = '/signin';
  static const generate = '/generate';
  static const repurpose = '/repurpose';
  static const calendar = '/calendar';
  static const history = '/history';
  static const settings = '/settings';
  static const brandVoice = '/brand-voice';
  static String result(String id) => '/result/$id';
}

class _RouterSession {
  const _RouterSession(this.resolving, this.signedIn);

  final bool resolving;
  final bool signedIn;
}

/// GoRouter with an auth guard: the session stream drives redirects and
/// full-app refresh via [refreshListenable].
final routerProvider = Provider<GoRouter>((ref) {
  final session =
      ValueNotifier<_RouterSession>(const _RouterSession(true, false));
  ref.onDispose(session.dispose);

  final sessionSub = ref.listen<AsyncValue<bool>>(
    sessionSignedInProvider,
    (_, next) {
      final resolving = next.isLoading && !next.hasValue;
      session.value = _RouterSession(resolving, next.asData?.value ?? false);
    },
    fireImmediately: true,
  );
  ref.onDispose(sessionSub.close);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: session,
    redirect: (context, state) {
      final current = session.value;
      final location = state.matchedLocation;

      // Splash until the first auth event arrives.
      if (current.resolving) {
        return location == Routes.splash ? null : Routes.splash;
      }

      final atSignIn = location == Routes.signIn;
      if (!current.signedIn) {
        return atSignIn ? null : Routes.signIn;
      }
      if (atSignIn || location == Routes.splash) {
        return Routes.generate;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.generate,
                builder: (context, state) => const GenerateScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.repurpose,
                builder: (context, state) => const RepurposeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.calendar,
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/result/:id',
        pageBuilder: (context, state) => _fadeSlidePage(
          state,
          ResultScreen(
            generationId: state.pathParameters['id']!,
            initial: state.extra is GenerationResult
                ? state.extra! as GenerationResult
                : null,
          ),
        ),
      ),
      GoRoute(
        path: Routes.brandVoice,
        pageBuilder: (context, state) =>
            _fadeSlidePage(state, const BrandVoiceScreen()),
      ),
    ],
  );
});

CustomTransitionPage<void> _fadeSlidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
