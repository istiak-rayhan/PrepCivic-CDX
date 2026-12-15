import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_hub_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/sign_up_screen.dart';
import '../features/auth/verify_email_screen.dart';
import '../features/exam/exam_hub_screen.dart';
import '../features/exam/exam_result_screen.dart';
import '../features/exam/exam_review_screen.dart';
import '../features/exam/exam_session_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/goal_screen.dart';
import '../features/onboarding/intro_screen.dart';
import '../features/onboarding/language_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/practice/practice_request.dart';
import '../features/practice/practice_session_screen.dart';
import '../features/practice/saved_questions_screen.dart';
import '../features/practice/topic_detail_screen.dart';
import '../features/practice/topics_screen.dart';
import '../features/premium/paywall_screen.dart';
import '../features/premium/purchase_success_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/invite_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/settings/app_language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/translation_language_screen.dart';
import '../features/shell/app_shell.dart';
import 'routes.dart';
import 'session.dart';
import 'settings.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Pure redirect rule, kept separate from GoRouter so it can be unit-tested.
String? redirectFor({
  required SessionState session,
  required bool onboardingDone,
  required String location,
}) {
  bool under(String prefix) =>
      location == prefix || location.startsWith('$prefix/');

  switch (session.status) {
    case SessionStatus.loading:
    case SessionStatus.error:
      return location == Routes.splash ? null : Routes.splash;
    case SessionStatus.verifyEmail:
      return location == Routes.verify ? null : Routes.verify;
    case SessionStatus.signedOut:
      if (under('/welcome') || (under(Routes.authHub) && location != Routes.verify)) {
        return null;
      }
      return onboardingDone ? Routes.authHub : Routes.language;
    case SessionStatus.ready:
      final entry =
          location == Routes.splash ||
          under('/welcome') ||
          location == Routes.verify;
      // Guests may open sign-up / log-in to convert their account.
      final authAllowed = session.isGuest && under(Routes.authHub);
      if (entry || (under(Routes.authHub) && !authAllowed)) return Routes.home;
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  CustomTransitionPage<void> modal(GoRouterState state, Widget child) =>
      CustomTransitionPage(
        key: state.pageKey,
        child: child,
        transitionsBuilder: (context, animation, _, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(
      session: ref.read(sessionProvider),
      onboardingDone: ref.read(settingsProvider).onboardingDone,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.language, builder: (_, _) => const LanguageScreen()),
      GoRoute(path: Routes.intro, builder: (_, _) => const IntroScreen()),
      GoRoute(path: Routes.goal, builder: (_, _) => const GoalScreen()),
      GoRoute(
        path: Routes.authHub,
        builder: (_, _) => const AuthHubScreen(),
        routes: [
          GoRoute(path: 'sign-up', builder: (_, _) => const SignUpScreen()),
          GoRoute(path: 'login', builder: (_, _) => const LoginScreen()),
          GoRoute(path: 'verify', builder: (_, _) => const VerifyEmailScreen()),
          GoRoute(
            path: 'forgot',
            builder: (_, s) => ForgotPasswordScreen(email: s.extra as String?),
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.practice,
                builder: (_, _) => const PracticeTopicsScreen(),
                routes: [
                  GoRoute(
                    path: 'topic/:slug',
                    builder: (_, s) =>
                        TopicDetailScreen(slug: s.pathParameters['slug']!),
                  ),
                  GoRoute(
                    path: 'saved',
                    builder: (_, _) => const SavedQuestionsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.exam,
                builder: (_, _) => const ExamHubScreen(),
                routes: [
                  GoRoute(
                    path: 'result/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => ExamResultScreen(
                      attemptId: int.parse(s.pathParameters['id']!),
                    ),
                  ),
                  GoRoute(
                    path: 'review/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => ExamReviewScreen(
                      attemptId: int.parse(s.pathParameters['id']!),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.progress,
                builder: (_, _) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'invite',
                    builder: (_, _) => const InviteScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: Routes.practiceSession,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, s) => modal(
          s,
          PracticeSessionScreen(request: s.extra! as PracticeRequest),
        ),
      ),
      GoRoute(
        path: Routes.examSession,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, s) => modal(s, const ExamSessionScreen()),
      ),
      GoRoute(
        path: Routes.paywall,
        parentNavigatorKey: rootNavigatorKey,
        pageBuilder: (_, s) => modal(s, const PaywallScreen()),
        routes: [
          GoRoute(
            path: 'success',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, _) => const PurchaseSuccessScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.settings,
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => const AppLanguageScreen(),
          ),
          GoRoute(
            path: 'translation',
            builder: (_, _) => const TranslationLanguageScreen(),
          ),
        ],
      ),
    ],
  );
});
