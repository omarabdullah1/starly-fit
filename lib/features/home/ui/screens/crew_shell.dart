import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_bottom_nav.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/ui/widgets/gym_logo.dart';
import '../../../booking/logic/trainer_schedule_cubit.dart';
import '../../../booking/ui/screens/trainer_schedule_screen.dart';
import '../../../breaks/logic/breaks_cubit.dart';
import '../../../breaks/ui/screens/breaks_board_screen.dart';
import '../../../clients/logic/clients_cubit.dart';
import '../../../clients/ui/screens/clients_screen.dart';
import '../../../insights/logic/insights_cubit.dart';
import '../../../insights/ui/screens/insights_screen.dart';
import '../../../reports/ui/screens/reports_screen.dart';
import '../../../requests/logic/requests_cubit.dart';
import '../../../requests/logic/requests_state.dart';
import '../../../requests/ui/screens/requests_screen.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../../targets/ui/screens/director_settings_screen.dart';
import '../../../targets/ui/screens/target_board_screen.dart';
import '../../../targets/ui/screens/trainer_target_screen.dart';
import '../../../team/logic/team_cubit.dart';
import '../../../team/ui/screens/branches_screen.dart';
import '../../../team/ui/screens/team_screen.dart';
import 'crew_home_hub_screen.dart';
import 'profile_screen.dart';

enum _Tab {
  home,
  today,
  members,
  target,
  insights,
  team,
  branches,
  breaks,
  requests,
  reports,
  settings,
  profile,
}

/// Crew home: mobile uses a clean 5-tab bottom bar starting with the 4-icon
/// Home Hub; desktop/web (>= 900px) uses a full persistent sidebar.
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

  List<_Tab> _tabsFor({required bool desktop}) => switch (_viewer.role) {
    UserRole.trainer => desktop
        ? [_Tab.home, _Tab.today, _Tab.members, _Tab.target, _Tab.requests, _Tab.profile]
        : [_Tab.home, _Tab.today, _Tab.members, _Tab.requests, _Tab.profile],
    UserRole.assistant => desktop
        ? [_Tab.home, _Tab.insights, _Tab.target, _Tab.breaks, _Tab.members, _Tab.requests, _Tab.profile]
        : [_Tab.home, _Tab.insights, _Tab.breaks, _Tab.requests, _Tab.profile],
    UserRole.fitnessManager => desktop
        ? [
            _Tab.home,
            _Tab.insights,
            _Tab.target,
            _Tab.team,
            _Tab.members,
            _Tab.breaks,
            _Tab.requests,
            _Tab.reports,
            _Tab.profile,
          ]
        : [_Tab.home, _Tab.insights, _Tab.team, _Tab.requests, _Tab.profile],
    _ => desktop
        ? [
            _Tab.home,
            _Tab.insights,
            _Tab.target,
            _Tab.team,
            _Tab.branches,
            _Tab.members,
            _Tab.requests,
            _Tab.reports,
            _Tab.settings,
            _Tab.profile,
          ]
        : [_Tab.home, _Tab.insights, _Tab.team, _Tab.requests, _Tab.profile],
  };

  void _goToOrPush(List<_Tab> tabs, _Tab tab, String fallbackRoute) {
    final idx = tabs.indexOf(tab);
    if (idx >= 0) {
      setState(() => _index = idx);
    } else {
      context.push(fallbackRoute);
    }
  }

  NeonNavItem _item(_Tab t, int reqBadge, int targetBadge) => switch (t) {
    _Tab.home => const NeonNavItem(icon: Icons.grid_view_rounded, label: 'Home'),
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
    _Tab.reports => const NeonNavItem(icon: Icons.picture_as_pdf_rounded, label: 'Reports'),
    _Tab.settings => const NeonNavItem(icon: Icons.payments_rounded, label: 'Pricing'),
    _Tab.profile => const NeonNavItem(icon: Icons.person_rounded, label: 'Profile'),
  };

  Widget _page(_Tab t, List<_Tab> tabs) => switch (t) {
    _Tab.home => CrewHomeHubScreen(
      onToday: () => _goToOrPush(tabs, _Tab.today, AppRoutes.crew),
      onMembers: () => _goToOrPush(tabs, _Tab.members, AppRoutes.clients),
      onTarget: () => _goToOrPush(
        tabs,
        _Tab.target,
        _viewer.role.isTrainer ? AppRoutes.trainerTargetPath(_viewer.uid) : AppRoutes.targets,
      ),
      onInsights: () => _goToOrPush(tabs, _Tab.insights, AppRoutes.crew),
      onTeam: () => _goToOrPush(tabs, _Tab.team, AppRoutes.crew),
      onBreaks: () => _goToOrPush(tabs, _Tab.breaks, AppRoutes.breaks),
      onRequests: () => _goToOrPush(tabs, _Tab.requests, AppRoutes.crew),
      onReports: () => _goToOrPush(tabs, _Tab.reports, AppRoutes.reports),
    ),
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
    _Tab.reports => const ReportsScreen(embedded: true),
    _Tab.settings => const DirectorSettingsScreen(embedded: true),
    _Tab.profile => const ProfileScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final role = _viewer.role;
    final desktop = MediaQuery.sizeOf(context).width >= 900;
    final tabs = _tabsFor(desktop: desktop);
    final safeIndex = _index.clamp(0, tabs.length - 1);

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _requests),
        if (_breaks != null) BlocProvider.value(value: _breaks!),
        if (_team != null) BlocProvider.value(value: _team!),
        if (role.isTrainer)
          BlocProvider(create: (_) => getIt<TrainerScheduleCubit>(param1: _viewer.uid)),
        BlocProvider(create: (_) => getIt<ClientsCubit>(param1: _viewer)),
        if (role.canSeeInsights) BlocProvider(create: (_) => getIt<InsightsCubit>(param1: _viewer)),
      ],
      child: BlocBuilder<RequestsCubit, RequestsState>(
        bloc: _requests,
        builder: (context, _) {
          final reqBadge = _requests.actionable.length;
          final now = DateTime.now();
          final targetRepo = getIt<TargetsRepository>();
          final Stream<int> targetStream = (!role.isManager && !role.isDirector)
              ? Stream.value(0)
              : role.isDirector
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
              final navItems = [for (final t in tabs) _item(t, reqBadge, targetBadge)];

              if (desktop) {
                return Scaffold(
                  backgroundColor: AppColors.background,
                  body: HudBackground(
                    child: Row(
                      children: [
                        _DesktopSidebar(
                          user: _viewer,
                          items: navItems,
                          selectedIndex: safeIndex,
                          onSelect: (i) => setState(() => _index = i),
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1280),
                              child: IndexedStack(
                                index: safeIndex,
                                children: [for (final t in tabs) _page(t, tabs)],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return Scaffold(
                backgroundColor: AppColors.background,
                extendBody: true,
                body: HudBackground(
                  child: SafeArea(
                    bottom: false,
                    child: IndexedStack(
                      index: safeIndex,
                      children: [for (final t in tabs) _page(t, tabs)],
                    ),
                  ),
                ),
                bottomNavigationBar: NeonBottomNav(
                  index: safeIndex,
                  onTap: (i) => setState(() => _index = i),
                  items: navItems,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.user,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final AppUser user;
  final List<NeonNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      decoration: const BoxDecoration(
        color: AppColors.backgroundRaised,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(
                children: [
                  const GymLogo(size: 32),
                  const SizedBox(width: 10),
                  const GymicsWordmark(fontSize: 18, showTagline: false, centered: false),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  InitialsAvatar(initials: user.initials, gender: user.gender, online: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: AppTypography.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.role.label,
                          style: AppTypography.caption.copyWith(color: AppColors.primary),
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                itemCount: items.length,
                itemBuilder: (context, i) {
                  final item = items[i];
                  final active = i == selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Material(
                      color: active ? AppColors.primarySoft : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => onSelect(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active ? AppColors.primaryMuted : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.icon,
                                size: 20,
                                color: active ? AppColors.primary : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: AppTypography.label.copyWith(
                                    color: active ? AppColors.textPrimary : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              if (item.badge > 0)
                                HudBadge(text: '${item.badge}', color: AppColors.danger),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
