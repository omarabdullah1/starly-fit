import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../logic/team_cubit.dart';
import '../../logic/team_state.dart';
import '../widgets/coach_join_qr_helper.dart';

/// Crew roster grouped by role; directors filter by branch.
class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewer = getIt<SessionStore>().requireUser;
    return BlocBuilder<TeamCubit, TeamState>(
      builder: (context, state) {
        final cubit = context.read<TeamCubit>();
        final crew = state.visibleCrew.where((u) => u.uid != viewer.uid).toList();
        final groups = <UserRole, List<AppUser>>{};
        for (final u in crew) {
          groups.putIfAbsent(u.role, () => []).add(u);
        }
        final order = [
          UserRole.fitnessManager,
          UserRole.assistant,
          UserRole.trainer,
        ].where(groups.containsKey).toList();

        return Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 140.h),
              children: [
                Row(
                  children: [
                    Text('TEAM', style: AppTypography.hudHeadline),
                    SizedBox(width: 10.w),
                    HudCounter(text: '${crew.length}'),
                    const Spacer(),
                    if (viewer.role.isManager || viewer.role.isDirector)
                      IconButton(
                        tooltip: 'Coach Join QR',
                        onPressed: () => showCoachJoinQrDialog(
                          context,
                          viewer: viewer,
                          branches: state.branches,
                          selectedBranchId: state.branchFilter,
                        ),
                        icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                      ),
                  ],
                ),
                if (viewer.role.isDirector && state.branches.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  HudChipBar(
                    padding: EdgeInsets.zero,
                    options: ['All', ...state.branches.map((b) => b.name)],
                    selected: state.branchFilter == null
                        ? 0
                        : state.branches.indexWhere((b) => b.id == state.branchFilter) + 1,
                    onChanged: (i) => cubit.filterBranch(i == 0 ? null : state.branches[i - 1].id),
                  ),
                ],
                if (state.status.isLoading)
                  Padding(
                    padding: EdgeInsets.only(top: 80.h),
                    child: const LoadingView(),
                  )
                else if (state.status == ViewStatus.failure)
                  ErrorView(message: state.error ?? 'Failed')
                else if (crew.isEmpty)
                  EmptyState(
                    icon: Icons.group_add_rounded,
                    title: 'No crew yet',
                    message: 'Add trainers and assistants to your branch.',
                    action: 'Add crew',
                    onAction: () => context.push(AppRoutes.crewNew),
                  )
                else
                  for (final role in order) ...[
                    SectionHeader(title: '${role.label}s', trailing: '${groups[role]!.length}'),
                    for (var i = 0; i < groups[role]!.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: _CrewTile(
                          user: groups[role]![i],
                          branchName: viewer.role.isDirector
                              ? state.branchName(groups[role]![i].branchId)
                              : null,
                        ).hudIn(i),
                      ),
                  ],
              ],
            ),
            Positioned(
              right: 28.w,
              bottom: 110.h,
              child: DiamondButton(
                icon: Icons.person_add_alt_1_rounded,
                tooltip: 'Add crew',
                onPressed: () => context.push(AppRoutes.crewNew),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CrewTile extends StatelessWidget {
  const _CrewTile({required this.user, this.branchName});

  final AppUser user;
  final String? branchName;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      onTap: () => context.push(AppRoutes.crewDetails(user.uid)),
      padding: EdgeInsets.all(12.r),
      child: Row(
        children: [
          InitialsAvatar(initials: user.initials, gender: user.gender, online: user.active),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: AppTypography.label.copyWith(fontSize: 14)),
                Text(
                  [user.email ?? '', ?branchName].where((s) => s.isNotEmpty).join(' · '),
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!user.active) const HudBadge(text: 'Disabled', color: AppColors.danger),
          if (user.role.isAssistant && user.permissions.finalApproveOffDay)
            const HudBadge(text: 'Full', color: AppColors.success),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
