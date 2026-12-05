import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/neon_bottom_nav.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/logic/trainer_schedule_cubit.dart';
import '../../../booking/ui/screens/trainer_schedule_screen.dart';
import '../../../breaks/logic/breaks_cubit.dart';
import '../../../breaks/ui/screens/breaks_board_screen.dart';
import '../../../clients/logic/clients_cubit.dart';
import '../../../clients/ui/screens/clients_screen.dart';
import '../../../insights/logic/insights_cubit.dart';
import '../../../insights/ui/screens/insights_screen.dart';
import '../../../requests/logic/requests_cubit.dart';
import '../../../requests/logic/requests_state.dart';
import '../../../requests/ui/screens/requests_screen.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../../targets/ui/screens/target_board_screen.dart';
import '../../../targets/ui/screens/trainer_target_screen.dart';
import '../../../team/logic/team_cubit.dart';
import '../../../team/ui/screens/branches_screen.dart';
import '../../../team/ui/screens/team_screen.dart';
import 'profile_screen.dart';

enum _Tab { today, members, target, insights, team, branches, breaks, requests, profile }

/// Crew home. Tabs per role:
/// - Trainer: TODAY · MEMBERS · TARGET · REQUESTS · PROFILE
/// - Assistant: INSIGHTS · TARGET · BREAKS · REQUESTS · PROFILE
/// - Manager: INSIGHTS · TARGET · TEAM · REQUESTS · PROFILE
/// - Director: INSIGHTS · TARGET · TEAM · REQUESTS · PROFILE
class CrewShell extends StatefulWidget {
  const CrewShell({super.key});

  @override
  State<CrewShell> createState() => _CrewShellState();
}

class _CrewShellState extends State<CrewShell> {
  int _index = 0;
  final _session = getIt<SessionStore>();
  late final AppUser _viewer = _session.requireUser;

  late final RequestsCubit _requests = getIt<RequestsCubit>(param1: _viewer);
  BreaksCubit? _breaks;
  TeamCubit? _team;

  @override
  void initState() {
    super.initState();
    if (!_viewer.role.isDirector) {
      _breaks = getIt<BreaksCubit>(param1: _viewer);
    }
    if (_viewer.role.isManager || _viewer.role.isDirector) {
      _team = getIt<TeamCubit>(param1: _viewer);
    }
    _session.addListener(_onProfileChanged);
  }

  /// Propagate live permission / schedule edits into long-lived cubits.
  void _onProfileChanged() {
    final u = _session.user;
    if (u == null) return;
    _requests.updateViewer(u);
    _breaks?.updateViewer(u);
    _team?.updateViewer(u);
  }

  @override
  void dispose() {
    _session.removeListener(_onProfileChanged);
    _requests.close();
    _breaks?.close();
    _team?.close();
    super.dispose();
  }

  List<_Tab> get _tabs => switch (_viewer.role) {
    UserRole.trainer => [_Tab.today, _Tab.members, _Tab.target, _Tab.requests, _Tab.profile],
    UserRole.assistant => [_Tab.insights, _Tab.target, _Tab.breaks, _Tab.requests, _Tab.profile],
    UserRole.fitnessManager => [_Tab.insights, _Tab.target, _Tab.team, _Tab.requests, _Tab.profile],
    _ => [_Tab.insights, _Tab.target, _Tab.team, _Tab.requests, _Tab.profile],
  };

  NeonNavItem _item(_Tab t, int reqBadge, int targetBadge) => switch (t) {
    _Tab.today => const NeonNavItem(icon: Icons.today_rounded, label: 'Today'),
    _Tab.members => const NeonNavItem(icon: Icons.groups_rounded, label: 'Members'),
    _Tab.target => NeonNavItem(
      icon: Icons.track_changes_rounded,
      label: 'Target',
      badge: targetBadge,
    ),
    _Tab.insights => const NeonNavItem(icon: Icons.insights_rounded, label: 'Insights'),
    _Tab.team => const NeonNavItem(icon: Icons.badge_rounded, label: 'Team'),
    _Tab.branches => const NeonNavItem(icon: Icons.store_mall_directory_rounded, label: 'Branches'),
    _Tab.breaks => const NeonNavItem(icon: Icons.front_hand_rounded, label: 'Breaks'),
    _Tab.requests => NeonNavItem(icon: Icons.inbox_rounded, label: 'Requests', badge: reqBadge),
    _Tab.profile => const NeonNavItem(icon: Icons.person_rounded, label: 'Profile'),
  };

  Widget _page(_Tab t) => switch (t) {
    _Tab.today => const TrainerScheduleScreen(),
    _Tab.members => const ClientsScreen(),
    _Tab.target =>
      _viewer.role.isTrainer
          ? TrainerTargetScreen(trainerId: _viewer.uid, embedded: true)
          : const TargetBoardScreen(embedded: true),
    _Tab.insights => const InsightsScreen(),
    _Tab.team => const TeamScreen(),
    _Tab.branches => const BranchesScreen(embedded: true),
    _Tab.breaks => const BreaksBoardScreen(),
    _Tab.requests => const RequestsScreen(),
    _Tab.profile => const ProfileScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    final role = _viewer.role;
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _requests),
        if (_breaks != null) BlocProvider.value(value: _breaks!),
        if (_team != null) BlocProvider.value(value: _team!),
        if (role.isTrainer)
          BlocProvider(create: (_) => getIt<TrainerScheduleCubit>(param1: _viewer.uid)),
        if (role.isTrainer || role.isAssistant)
          BlocProvider(create: (_) => getIt<ClientsCubit>(param1: _viewer)),
        if (role.canSeeInsights) BlocProvider(create: (_) => getIt<InsightsCubit>(param1: _viewer)),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: HudBackground(
          child: SafeArea(
            bottom: false,
            child: IndexedStack(index: _index, children: [for (final t in tabs) _page(t)]),
          ),
        ),
        bottomNavigationBar: BlocBuilder<RequestsCubit, RequestsState>(
          bloc: _requests,
          builder: (context, _) {
            final reqBadge = _requests.actionable.length;
            final now = DateTime.now();
            if (!role.isManager && !role.isDirector) {
              return NeonBottomNav(
                index: _index,
                onTap: (i) => setState(() => _index = i),
                items: [for (final t in tabs) _item(t, reqBadge, 0)],
              );
            }
            final targetRepo = getIt<TargetsRepository>();
            final targetStream = role.isDirector
                ? targetRepo.watchMonthTargets(now.year, now.month).map(
                    (list) => list.where((t) => t.hasPendingDistribution).length,
                  )
                : (_viewer.branchId?.isNotEmpty == true
                      ? targetRepo
                            .watchBranchTarget(_viewer.branchId!, now.year, now.month)
                            .map((t) => (t?.hasPendingDistribution ?? false) ? 1 : 0)
                      : Stream.value(0));
            return StreamBuilder<int>(
              stream: targetStream,
              builder: (context, tSnap) {
                final targetBadge = tSnap.data ?? 0;
                return NeonBottomNav(
                  index: _index,
                  onTap: (i) => setState(() => _index = i),
                  items: [for (final t in tabs) _item(t, reqBadge, targetBadge)],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
