import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/ui/screens/coach_qr_join_screen.dart';
import '../../features/auth/ui/screens/crew_login_screen.dart';
import '../../features/auth/ui/screens/member_login_screen.dart';
import '../../features/auth/ui/screens/member_qr_join_screen.dart';
import '../../features/auth/ui/screens/splash_screen.dart';
import '../../features/auth/ui/screens/welcome_screen.dart';
import '../../features/breaks/ui/screens/breaks_board_screen.dart';
import '../../features/clients/data/models/body_metric.dart';
import '../../features/clients/data/models/client.dart';
import '../../features/clients/ui/screens/client_detail_screen.dart';
import '../../features/clients/ui/screens/client_form_screen.dart';
import '../../features/clients/ui/screens/clients_screen.dart';
import '../../features/clients/ui/screens/metric_form_screen.dart';
import '../../features/clients/ui/screens/renewal_request_screen.dart';
import '../../features/history/logic/session_history_state.dart';
import '../../features/history/ui/screens/session_history_screen.dart';
import '../../features/home/ui/screens/crew_shell.dart';
import '../../features/home/ui/screens/member_shell.dart';
import '../../features/insights/ui/screens/leaderboard_screen.dart';
import '../../features/reports/ui/screens/reports_screen.dart';
import '../../features/requests/ui/screens/leave_request_screen.dart';
import '../../features/targets/ui/screens/director_settings_screen.dart';
import '../../features/targets/ui/screens/target_board_screen.dart';
import '../../features/targets/ui/screens/trainer_target_screen.dart';
import '../../features/team/ui/screens/branches_screen.dart';
import '../../features/team/ui/screens/crew_detail_screen.dart';
import '../../features/team/ui/screens/crew_form_screen.dart';
import '../../features/team/ui/screens/schedule_settings_screen.dart';
import '../di/injection.dart';
import '../session/session_store.dart';
import '../widgets/hud_common.dart';
import '../widgets/hud_scaffold.dart';
import 'app_routes.dart';

/// Declarative app navigation built with go_router. Redirects follow the
/// [SessionStore]: splash until restored, auth screens when signed out,
/// and the role's home shell when signed in.
class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: getIt<SessionStore>(),
    redirect: (context, state) {
      final session = getIt<SessionStore>();
      final loc = state.matchedLocation;
      if (!session.isReady) return loc == AppRoutes.splash ? null : AppRoutes.splash;

      final onAuth = AppRoutes.authRoutes.contains(loc);
      if (!session.isLoggedIn) return onAuth ? null : AppRoutes.welcome;

      final isCrew = session.user!.role.isCrew;
      final home = isCrew ? AppRoutes.crew : AppRoutes.member;
      if (loc == AppRoutes.splash || onAuth) return home;
      if (isCrew && loc == AppRoutes.member) return AppRoutes.crew;
      if (!isCrew &&
          loc != AppRoutes.member &&
          loc != AppRoutes.renewal &&
          !loc.endsWith('/metric')) {
        return AppRoutes.member;
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.welcome,
        pageBuilder: (context, state) => _fade(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.crewLogin,
        pageBuilder: (context, state) => _slide(state, const CrewLoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.memberLogin,
        pageBuilder: (context, state) => _slide(state, const MemberLoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.memberQrJoin,
        pageBuilder: (context, state) => _slide(state, const MemberQrJoinScreen()),
      ),
      GoRoute(
        path: AppRoutes.coachQrJoin,
        pageBuilder: (context, state) => _slide(state, const CoachQrJoinScreen()),
      ),
      GoRoute(
        path: AppRoutes.renewal,
        pageBuilder: (context, state) => _slide(
          state,
          RenewalRequestScreen(initialTrainerId: state.extra as String?),
        ),
      ),
      GoRoute(
        path: AppRoutes.targets,
        pageBuilder: (context, state) => _slide(state, const TargetBoardScreen()),
      ),
      GoRoute(
        path: AppRoutes.trainerTarget,
        pageBuilder: (context, state) =>
            _slide(state, TrainerTargetScreen(trainerId: state.pathParameters['uid'] ?? '')),
      ),
      GoRoute(
        path: AppRoutes.directorSettings,
        pageBuilder: (context, state) => _slide(state, const DirectorSettingsScreen()),
      ),
      GoRoute(
        path: AppRoutes.reports,
        pageBuilder: (context, state) => _slide(state, const ReportsScreen()),
      ),
      GoRoute(
        path: AppRoutes.member,
        pageBuilder: (context, state) => _fade(state, const MemberShell()),
      ),
      GoRoute(
        path: AppRoutes.crew,
        pageBuilder: (context, state) => _fade(state, const CrewShell()),
      ),
      GoRoute(
        path: AppRoutes.clients,
        pageBuilder: (context, state) => _slide(state, const ClientsScreen(standalone: true)),
      ),
      GoRoute(
        path: AppRoutes.clientNew,
        pageBuilder: (context, state) => _slide(state, const ClientFormScreen()),
      ),
      GoRoute(
        path: AppRoutes.client,
        pageBuilder: (context, state) =>
            _slide(state, ClientDetailScreen(clientId: state.pathParameters['id'] ?? '')),
      ),
      GoRoute(
        path: AppRoutes.clientEdit,
        pageBuilder: (context, state) =>
            _slide(state, ClientFormScreen(initial: state.extra as Client?)),
      ),
      GoRoute(
        path: AppRoutes.clientMetric,
        pageBuilder: (context, state) {
          final extra = state.extra;
          return _slide(
            state,
            MetricFormScreen(
              clientId: state.pathParameters['id'] ?? '',
              initial: extra is BodyMetric ? extra : null,
              latest: extra is Client ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.crewNew,
        pageBuilder: (context, state) => _slide(state, const CrewFormScreen()),
      ),
      GoRoute(
        path: AppRoutes.crewMember,
        pageBuilder: (context, state) =>
            _slide(state, CrewDetailScreen(uid: state.pathParameters['uid'] ?? '')),
      ),
      GoRoute(
        path: AppRoutes.schedule,
        pageBuilder: (context, state) =>
            _slide(state, ScheduleSettingsScreen(uid: state.pathParameters['uid'] ?? '')),
      ),
      GoRoute(
        path: AppRoutes.branches,
        pageBuilder: (context, state) => _slide(state, const BranchesScreen()),
      ),
      GoRoute(
        path: AppRoutes.leaderboard,
        pageBuilder: (context, state) => _slide(state, const LeaderboardScreen()),
      ),
      GoRoute(
        path: AppRoutes.leave,
        pageBuilder: (context, state) => _slide(state, const LeaveRequestScreen()),
      ),
      GoRoute(
        path: AppRoutes.trainerHistory,
        pageBuilder: (context, state) => _slide(
          state,
          SessionHistoryScreen(
            scope: HistoryScope.trainer,
            targetId: state.pathParameters['uid'],
            title: state.extra is String ? state.extra as String : 'Sessions',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.memberHistory,
        pageBuilder: (context, state) {
          final args = state.extra is MemberHistoryArgs ? state.extra as MemberHistoryArgs : null;
          return _slide(
            state,
            SessionHistoryScreen(
              scope: HistoryScope.member,
              targetId: state.pathParameters['id'],
              title: args?.name ?? 'Sessions',
              ownTrainerId: args?.ownTrainerId,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.branchHistory,
        pageBuilder: (context, state) => _slide(
          state,
          const SessionHistoryScreen(scope: HistoryScope.branch, title: 'Sessions by trainer'),
        ),
      ),
      GoRoute(
        path: AppRoutes.breaks,
        pageBuilder: (context, state) => _slide(state, const BreaksBoardScreen(standalone: true)),
      ),
    ],
    errorBuilder: (context, state) => HudScaffold(
      title: 'Lost',
      body: EmptyState(
        icon: Icons.explore_off_rounded,
        title: 'Route not found',
        message: state.uri.path,
      ),
    ),
  );

  static CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
      CustomTransitionPage(
        key: state.pageKey,
        child: child,
        transitionDuration: const Duration(milliseconds: 380),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );

  static CustomTransitionPage<void> _slide(GoRouterState state, Widget child) =>
      CustomTransitionPage(
        key: state.pageKey,
        child: child,
        transitionDuration: const Duration(milliseconds: 320),
        transitionsBuilder: (context, animation, _, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
        },
      );
}
