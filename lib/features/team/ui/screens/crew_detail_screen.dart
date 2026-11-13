import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/avatar_stage.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../data/models/branch.dart';
import '../../data/repositories/team_repository.dart';
import '../../logic/team_cubit.dart';
import '../../logic/team_state.dart';

/// Crew profile: schedule, assistant permissions (manager), transfer and
/// activation (director).
class CrewDetailScreen extends StatelessWidget {
  const CrewDetailScreen({super.key, required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TeamCubit>(param1: getIt<SessionStore>().requireUser),
      child: StreamBuilder<AppUser?>(
        stream: getIt<TeamRepository>().watchUser(uid),
        builder: (context, snap) {
          final user = snap.data;
          if (user == null) {
            return HudScaffold(
              title: 'Crew',
              body: snap.connectionState == ConnectionState.waiting
                  ? const LoadingView()
                  : const EmptyState(icon: Icons.person_off_rounded, title: 'Not found'),
            );
          }
          return _CrewDetailView(user: user);
        },
      ),
    );
  }
}

class _CrewDetailView extends StatelessWidget {
  const _CrewDetailView({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final me = getIt<SessionStore>().requireUser;
    final canManage = me.role.isDirector || (me.role.isManager && me.branchId == user.branchId);
    final canEditSchedule =
        canManage || (me.role.isAssistant && user.role.isTrainer && me.branchId == user.branchId);

    return BlocConsumer<TeamCubit, TeamState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<TeamCubit>().clearMessage();
      },
      builder: (context, state) {
        final cubit = context.read<TeamCubit>();
        return HudScaffold(
          title: user.firstName,
          body: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 40.h),
            children: [
              Center(
                child: AvatarStage(gender: user.gender, height: 200.h, interactive: false),
              ),
              SizedBox(height: 10.h),
              Center(child: Text(user.name, style: AppTypography.hudHeadline)),
              SizedBox(height: 6.h),
              Center(
                child: Wrap(
                  spacing: 6.w,
                  children: [
                    HudBadge(text: user.role.label),
                    HudBadge(text: state.branchName(user.branchId), color: AppColors.textSecondary),
                    if (!user.active) const HudBadge(text: 'Disabled', color: AppColors.danger),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              HudCard(
                child: Column(
                  children: [
                    _row('Email', user.email ?? '-'),
                    _row('Phone', user.phone ?? '-'),
                    _row(
                      'Work days',
                      user.schedule.days.map((d) => DateX.weekdayNames[d]).join(' '),
                    ),
                    _row(
                      'Hours',
                      '${DateX.hourLabel(user.schedule.startHour)} – ${DateX.hourLabel(user.schedule.endHour)}',
                    ),
                    if (user.role.isTrainer) ...[
                      _row('Breaks', '${user.breakSplits} × ${user.minutesPerBreak} min'),
                      _row('Cover trainers', '${user.coverTrainerIds.length}'),
                    ],
                    if (user.offDates.isNotEmpty)
                      _row(
                        'Upcoming off days',
                        '${user.offDates.where((d) => d.compareTo(DateX.dayKey(DateTime.now())) >= 0).length}',
                      ),
                  ],
                ),
              ),
              if (user.role.isTrainer) ...[
                SizedBox(height: 10.h),
                NeonButton(
                  label: 'Sessions history',
                  icon: Icons.history_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () =>
                      context.push(AppRoutes.trainerHistoryPath(user.uid), extra: user.firstName),
                ),
              ],
              if (canEditSchedule && !user.role.isDirector) ...[
                SizedBox(height: 10.h),
                NeonButton(
                  label: 'Edit schedule & breaks',
                  icon: Icons.schedule_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.schedulePath(user.uid)),
                ),
              ],
              if (user.role.isAssistant && canManage) ...[
                const SectionHeader(title: 'Assistant permissions'),
                HudCard(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: user.permissions.finalApproveOffDay,
                        onChanged: state.submitting
                            ? null
                            : (v) => cubit.saveUser(
                                user.copyWith(
                                  permissions: user.permissions.copyWith(finalApproveOffDay: v),
                                ),
                                ok: v ? 'Full authority granted' : 'Manager approval required',
                              ),
                        title: Text(
                          'Full authority on off-day sessions',
                          style: AppTypography.label,
                        ),
                        subtitle: Text(
                          'Assistant approval is final — no manager step.',
                          style: AppTypography.caption,
                        ),
                      ),
                      const Divider(),
                      SwitchListTile(
                        value: user.permissions.delegateBreakApprover,
                        onChanged: state.submitting
                            ? null
                            : (v) => cubit.saveUser(
                                user.copyWith(
                                  permissions: user.permissions.copyWith(delegateBreakApprover: v),
                                ),
                              ),
                        title: Text('Appoint break approvers', style: AppTypography.label),
                        subtitle: Text(
                          'Can let a trainer approve other trainers\' breaks.',
                          style: AppTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (canManage) ...[
                const SectionHeader(title: 'Admin'),
                if (me.role.isDirector)
                  Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: NeonButton(
                      label: 'Transfer to branch',
                      icon: Icons.swap_horiz_rounded,
                      variant: NeonVariant.ghost,
                      loading: state.submitting,
                      onPressed: () => _transfer(context, cubit, state.branches),
                    ),
                  ),
                NeonButton(
                  label: user.active ? 'Disable account' : 'Enable account',
                  icon: user.active ? Icons.block_rounded : Icons.check_circle_rounded,
                  variant: user.active ? NeonVariant.danger : NeonVariant.primary,
                  onPressed: () async {
                    final ok = await confirmHud(
                      context,
                      title: user.active ? 'Disable account' : 'Enable account',
                      message: user.active
                          ? '${user.name} will not be able to sign in.'
                          : '${user.name} can sign in again.',
                      danger: user.active,
                    );
                    if (ok) cubit.saveUser(user.copyWith(active: !user.active));
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: EdgeInsets.symmetric(vertical: 6.h),
    child: Row(
      children: [
        Text(k, style: AppTypography.caption),
        const Spacer(),
        Flexible(
          child: Text(v, style: AppTypography.bodyMedium, textAlign: TextAlign.end),
        ),
      ],
    ),
  );

  Future<void> _transfer(BuildContext context, TeamCubit cubit, List<Branch> branches) async {
    final options = branches.where((b) => b.id != user.branchId).toList();
    if (options.isEmpty) {
      showHudSnack(context, 'No other branches', error: true);
      return;
    }
    final target = await showModalBottomSheet<Branch>(
      context: context,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TRANSFER ${user.firstName.toUpperCase()}', style: AppTypography.hudHeadline),
            if (user.role.isTrainer)
              Text('Their members move with them.', style: AppTypography.caption),
            SizedBox(height: 10.h),
            for (final b in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.store_mall_directory_rounded, color: AppColors.primary),
                title: Text(b.name, style: AppTypography.body),
                subtitle: Text(b.managerName ?? 'No manager', style: AppTypography.caption),
                onTap: () => Navigator.pop(context, b),
              ),
          ],
        ),
      ),
    );
    if (target != null) await cubit.transfer(user, target);
  }
}
