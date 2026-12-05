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
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../targets/data/models/branch_target.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../data/models/branch.dart';
import '../../data/repositories/team_repository.dart';
import '../../logic/team_cubit.dart';
import '../../logic/team_state.dart';

/// Crew profile: shift/schedule, assistant permissions (manager), 15% discount
/// unlock (director), manager comments to trainer, transfer & activation.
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

class _CrewDetailView extends StatefulWidget {
  const _CrewDetailView({required this.user});

  final AppUser user;

  @override
  State<_CrewDetailView> createState() => _CrewDetailViewState();
}

class _CrewDetailViewState extends State<_CrewDetailView> {
  final _commentCtrl = TextEditingController();
  bool _sendingComment = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendComment(AppUser me) async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sendingComment = true);
    final r = await getIt<TargetsRepository>().addTrainerComment(
      trainer: widget.user,
      author: me,
      text: text,
    );
    if (!mounted) return;
    setState(() => _sendingComment = false);
    r.when(
      success: (_) {
        _commentCtrl.clear();
        FocusScope.of(context).unfocus();
        showHudSnack(context, 'Comment sent to ${widget.user.firstName}');
      },
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  Future<void> _pickTransferDates(TeamCubit cubit, AppUser user) async {
    final now = DateX.today();
    final range = await showDateRangePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (range == null) return;
    await cubit.saveUser(
      user.copyWith(
        permissions: user.permissions.copyWith(
          approveMemberTransfer: true,
          transferAuthFrom: DateX.dayKey(range.start),
          transferAuthTo: DateX.dayKey(range.end),
        ),
      ),
      ok: 'Transfer authority granted for selected dates',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final me = getIt<SessionStore>().requireUser;
    final canManage = me.role.isDirector || (me.role.isManager && me.branchId == user.branchId);
    final canEditSchedule =
        canManage || (me.role.isAssistant && user.role.isTrainer && me.branchId == user.branchId);
    final canCommentTrainer =
        user.role.isTrainer && (me.role.isDirector || (me.role.isManager && me.branchId == user.branchId));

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
                child: GymicsCrest(initials: user.initials, size: 108.r),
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
                    if (user.role.isTrainer && user.discount15Unlocked)
                      const HudBadge(text: '15% Unlocked', color: AppColors.success),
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
                      'Shift',
                      '${user.schedule.shiftType.label} · '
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
              if (user.role.isTrainer || user.role.isAssistant) ...[
                SizedBox(height: 10.h),
                NeonButton(
                  label: 'Target & Revenue Details',
                  icon: Icons.track_changes_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.trainerTargetPath(user.uid)),
                ),
              ],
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
                  label: 'Edit shift, schedule & breaks',
                  icon: Icons.schedule_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.schedulePath(user.uid)),
                ),
              ],
              if (user.role.isTrainer && me.role.isDirector) ...[
                const SectionHeader(title: 'Financial Permissions'),
                HudCard(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                  child: SwitchListTile(
                    value: user.discount15Unlocked,
                    onChanged: state.submitting
                        ? null
                        : (v) => cubit.saveUser(
                            user.copyWith(discount15Unlocked: v),
                            ok: v ? '15% discount unlocked' : '15% discount locked',
                          ),
                    title: Text('Unlock 15% Discount Tier', style: AppTypography.label),
                    subtitle: Text(
                      'Default is 5% & 10% only. Director unlocks 15%.',
                      style: AppTypography.caption,
                    ),
                  ),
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
                      const Divider(),
                      SwitchListTile(
                        value: user.permissions.approveMemberTransfer,
                        onChanged: state.submitting
                            ? null
                            : (v) => cubit.saveUser(
                                user.copyWith(
                                  permissions: user.permissions.copyWith(
                                    approveMemberTransfer: v,
                                    clearTransferDates: !v,
                                  ),
                                ),
                                ok: v
                                    ? 'Member transfer authority granted'
                                    : 'Transfer authority revoked',
                              ),
                        title: Text('Approve member transfers', style: AppTypography.label),
                        subtitle: Text(
                          user.permissions.transferAuthFrom != null
                              ? 'Valid: ${user.permissions.transferAuthFrom} → ${user.permissions.transferAuthTo ?? user.permissions.transferAuthFrom}'
                              : 'Allows approving member transfers between coaches.',
                          style: AppTypography.caption,
                        ),
                      ),
                      if (user.permissions.approveMemberTransfer)
                        Padding(
                          padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 10.h),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _pickTransferDates(cubit, user),
                                  icon: const Icon(Icons.date_range_rounded, size: 16),
                                  label: Text(
                                    user.permissions.transferAuthFrom == null
                                        ? 'Set Temporary / Date Range'
                                        : 'Change Dates',
                                  ),
                                ),
                              ),
                              if (user.permissions.transferAuthFrom != null) ...[
                                SizedBox(width: 8.w),
                                IconButton(
                                  tooltip: 'Make permanent',
                                  onPressed: () => cubit.saveUser(
                                    user.copyWith(
                                      permissions: user.permissions.copyWith(
                                        clearTransferDates: true,
                                      ),
                                    ),
                                    ok: 'Transfer authority is now permanent',
                                  ),
                                  icon: const Icon(Icons.all_inclusive_rounded, color: AppColors.primary),
                                ),
                              ],
                            ],
                          ),
                        ),
                      const Divider(),
                      SwitchListTile(
                        value: user.permissions.distributeTargets,
                        onChanged: state.submitting
                            ? null
                            : (v) => cubit.saveUser(
                                user.copyWith(
                                  permissions: user.permissions.copyWith(distributeTargets: v),
                                ),
                                ok: v
                                    ? 'Target distribution permission granted'
                                    : 'Target distribution permission revoked',
                              ),
                        title: Text('Distribute monthly targets', style: AppTypography.label),
                        subtitle: Text(
                          'Lets this assistant distribute branch target across staff (needs manager confirmation).',
                          style: AppTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (canCommentTrainer) ...[
                const SectionHeader(title: 'Manager Comments to Coach'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentCtrl,
                        maxLines: 2,
                        minLines: 1,
                        decoration: const InputDecoration(
                          hintText: 'Write direct feedback / comment to coach...',
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    IconButton(
                      onPressed: _sendingComment ? null : () => _sendComment(me),
                      icon: const Icon(Icons.send_rounded, color: AppColors.primary),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                StreamBuilder<List<TrainerComment>>(
                  stream: getIt<TargetsRepository>().watchTrainerComments(user.uid),
                  builder: (context, cSnap) {
                    final comments = cSnap.data ?? const [];
                    if (comments.isEmpty) {
                      return Text('No manager comments yet.', style: AppTypography.caption);
                    }
                    return Column(
                      children: [
                        for (final c in comments.take(5))
                          Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: HudCard(
                              accent: c.read ? AppColors.borderBright : AppColors.primary,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.text, style: AppTypography.bodyMedium),
                                  SizedBox(height: 4.h),
                                  Text(
                                    '${c.authorName} (${c.authorRole}) · ${DateX.short(c.createdAt)} ${DateX.time(c.createdAt)}',
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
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
    final user = widget.user;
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
