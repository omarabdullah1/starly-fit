import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/segmented_bar.dart';
import '../../../auth/data/models/app_user.dart';
import '../../data/models/break_record.dart';
import '../../logic/breaks_cubit.dart';
import '../../logic/breaks_state.dart';

/// Approver board: pending hands, running breaks, per-trainer counters
/// and break-approver delegations.
class BreaksBoardScreen extends StatelessWidget {
  const BreaksBoardScreen({super.key, this.standalone = false});

  /// Opened as its own route (e.g. by a delegated trainer).
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    if (!standalone) return const _BoardView();
    return BlocProvider(
      create: (_) => getIt<BreaksCubit>(param1: getIt<SessionStore>().requireUser),
      child: const HudScaffold(title: 'Break Board', body: _BoardView()),
    );
  }
}

class _BoardView extends StatelessWidget {
  const _BoardView();

  @override
  Widget build(BuildContext context) {
    final me = getIt<SessionStore>().requireUser;
    return BlocConsumer<BreaksCubit, BreaksState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<BreaksCubit>().clearMessage();
      },
      builder: (context, state) {
        final cubit = context.read<BreaksCubit>();
        if (!cubit.canApprove) {
          return const EmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'Not an approver today',
            message: 'An assistant can appoint you as break approver.',
          );
        }
        final pending = state.pendingApprovals.where((b) => b.trainerId != me.uid).toList();
        final today = DateX.dayKey(DateTime.now());
        final activeDelegations = state.delegations
            .where((d) => d.toDay.compareTo(today) >= 0)
            .toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
          children: [
            Text('BREAKS', style: AppTypography.hudHeadline),
            Text(DateX.pretty(DateTime.now()), style: AppTypography.caption),
            SectionHeader(title: 'Raised hands', trailing: '${pending.length}'),
            if (pending.isEmpty)
              Text('No pending requests.', style: AppTypography.caption)
            else
              for (var i = 0; i < pending.length; i++)
                _PendingTile(
                  record: pending[i],
                  taken: state.takenBy(pending[i].trainerId),
                  busy: state.busyId == pending[i].id,
                  onApprove: () => cubit.approve(pending[i]),
                  onReject: () => cubit.reject(pending[i]),
                ).hudIn(i),
            SectionHeader(title: 'On break now', trailing: '${state.activeNow.length}'),
            if (state.activeNow.isEmpty)
              Text('Everyone is on the floor.', style: AppTypography.caption)
            else
              for (final b in state.activeNow) _ActiveTile(record: b),
            SectionHeader(title: 'Trainers today', trailing: '${state.trainers.length}'),
            for (final t in state.trainers)
              _TrainerQuotaTile(
                trainer: t,
                taken: state.takenBy(t.uid),
                minutes: state.minutesBy(t.uid),
              ),
            SectionHeader(title: 'Break approvers', trailing: '${activeDelegations.length}'),
            for (final d in activeDelegations)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: HudCard(
                  child: Row(
                    children: [
                      const Icon(Icons.verified_user_rounded, color: AppColors.primary),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(d.delegateName, style: AppTypography.label),
                            Text(
                              d.fromDay == d.toDay
                                  ? DateX.pretty(DateX.parseDay(d.fromDay))
                                  : '${DateX.short(DateX.parseDay(d.fromDay))} → ${DateX.short(DateX.parseDay(d.toDay))}',
                              style: AppTypography.caption,
                            ),
                            if (d.reason != null) Text(d.reason!, style: AppTypography.caption),
                          ],
                        ),
                      ),
                      if (cubit.canDelegate)
                        IconButton(
                          tooltip: 'Revoke',
                          onPressed: () => cubit.revoke(d),
                          icon: const Icon(Icons.close_rounded, color: AppColors.danger),
                        ),
                    ],
                  ),
                ),
              ),
            if (cubit.canDelegate) ...[
              SizedBox(height: 6.h),
              NeonButton(
                label: 'Appoint break approver',
                icon: Icons.person_add_alt_1_rounded,
                variant: NeonVariant.ghost,
                onPressed: () => _delegate(context, cubit, state.trainers),
              ),
            ] else if (me.role.isAssistant)
              Text(
                'Your manager has not granted you permission to appoint approvers.',
                style: AppTypography.caption,
              ),
          ],
        );
      },
    );
  }

  Future<void> _delegate(BuildContext context, BreaksCubit cubit, List<AppUser> trainers) async {
    if (trainers.isEmpty) {
      showHudSnack(context, 'No trainers in this branch', error: true);
      return;
    }
    AppUser? picked;
    var range = DateTimeRange(start: DateX.today(), end: DateX.today());
    final reason = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            20.h,
            20.w,
            MediaQuery.viewInsetsOf(context).bottom + 28.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('BREAK APPROVER', style: AppTypography.hudHeadline),
              Text(
                'This trainer can approve other trainers\' breaks for the period.',
                style: AppTypography.caption,
              ),
              SizedBox(height: 14.h),
              DropdownButtonFormField<AppUser>(
                initialValue: picked,
                dropdownColor: AppColors.surfaceHigh,
                decoration: const InputDecoration(hintText: 'Choose trainer'),
                items: [for (final t in trainers) DropdownMenuItem(value: t, child: Text(t.name))],
                onChanged: (v) => setSheet(() => picked = v),
              ),
              SizedBox(height: 12.h),
              OutlinedButton.icon(
                onPressed: () async {
                  final r = await showDateRangePicker(
                    context: context,
                    firstDate: DateX.today(),
                    lastDate: DateX.today().add(const Duration(days: 120)),
                    initialDateRange: range,
                  );
                  if (r != null) setSheet(() => range = r);
                },
                icon: const Icon(Icons.date_range_rounded),
                label: Text(
                  DateX.sameDay(range.start, range.end)
                      ? DateX.pretty(range.start)
                      : '${DateX.short(range.start)} → ${DateX.short(range.end)}',
                ),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: reason,
                decoration: const InputDecoration(hintText: 'Reason (optional)'),
              ),
              SizedBox(height: 18.h),
              NeonButton(
                label: 'Appoint',
                onPressed: picked == null ? null : () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true && picked != null) {
      await cubit.delegate(
        trainer: picked!,
        fromDay: DateX.dayKey(range.start),
        toDay: DateX.dayKey(range.end),
        reason: reason.text.trim().isEmpty ? null : reason.text.trim(),
      );
    }
    reason.dispose();
  }
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.record,
    required this.taken,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final BreakRecord record;
  final int taken;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: HudNotice(
        icon: Icons.front_hand_rounded,
        color: AppColors.warning,
        title: record.trainerName,
        message:
            'Raised ${DateX.time(record.requestedAt)} · '
            '${record.plannedMinutes} min · $taken taken today',
        actions: busy
            ? Padding(padding: EdgeInsets.all(12.r), child: const LoadingView())
            : Row(
                children: [
                  Expanded(
                    child: TextButton(onPressed: onReject, child: const Text('DECLINE')),
                  ),
                  Container(width: 1, height: 36.h, color: AppColors.border),
                  Expanded(
                    child: TextButton(onPressed: onApprove, child: const Text('APPROVE')),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActiveTile extends StatelessWidget {
  const _ActiveTile({required this.record});

  final BreakRecord record;

  @override
  Widget build(BuildContext context) {
    final ends = record.endsAt;
    final left = ends == null ? 0 : ends.difference(DateTime.now()).inMinutes;
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: HudCard(
        accent: left >= 0 ? AppColors.success : AppColors.danger,
        child: Row(
          children: [
            Expanded(child: Text(record.trainerName, style: AppTypography.label)),
            Text(
              left >= 0 ? '$left min left' : '${-left} min over',
              style: AppTypography.label.copyWith(
                color: left >= 0 ? AppColors.success : AppColors.danger,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainerQuotaTile extends StatelessWidget {
  const _TrainerQuotaTile({required this.trainer, required this.taken, required this.minutes});

  final AppUser trainer;
  final int taken;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: HudCard(
        padding: EdgeInsets.all(12.r),
        child: Row(
          children: [
            InitialsAvatar(initials: trainer.initials, gender: trainer.gender, size: 36.r),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(trainer.name, style: AppTypography.label)),
                      Text(
                        '$taken/${trainer.breakSplits} · $minutes/${trainer.breakMinutesPerDay}m',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  SegmentedBar(
                    progress: trainer.breakSplits == 0 ? 0 : taken / trainer.breakSplits,
                    segments: trainer.breakSplits,
                    height: 4.h,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
