import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/segmented_bar.dart';
import '../../data/models/break_record.dart';
import '../../logic/breaks_cubit.dart';
import '../../logic/breaks_state.dart';

/// Trainer "raise hand" break widget with daily quota.
class BreakPanel extends StatelessWidget {
  const BreakPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final trainer = getIt<SessionStore>().requireUser;
    return BlocConsumer<BreaksCubit, BreaksState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<BreaksCubit>().clearMessage();
      },
      builder: (context, state) {
        final cubit = context.read<BreaksCubit>();
        final open = state.myOpen;
        final pendingOthers = state.pendingApprovals
            .where((b) => b.trainerId != trainer.uid)
            .length;

        return Column(
          children: [
            HudCard(
              highlighted: open?.status == BreakStatus.active,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('BREAKS', style: AppTypography.hudTitle),
                      SizedBox(width: 8.w),
                      Text(
                        '${state.myTaken}/${trainer.breakSplits} · '
                        '${state.myUsedMinutes}/${trainer.breakMinutesPerDay} min',
                        style: AppTypography.caption,
                      ),
                      const Spacer(),
                      if (open != null)
                        HudBadge(
                          text: open.status.label,
                          color: open.status == BreakStatus.active
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  SegmentedBar(
                    progress: trainer.breakSplits == 0 ? 0 : state.myTaken / trainer.breakSplits,
                    segments: trainer.breakSplits,
                    height: 5.h,
                  ),
                  SizedBox(height: 12.h),
                  _body(context, cubit, state, open, trainer.minutesPerBreak),
                ],
              ),
            ),
            if (cubit.canApprove && pendingOthers > 0) ...[
              SizedBox(height: 10.h),
              HudNotice(
                icon: Icons.verified_user_rounded,
                title: 'You are break approver today',
                message: '$pendingOthers trainer(s) waiting for approval.',
                actions: TextButton(
                  onPressed: () => context.push(AppRoutes.breaks),
                  child: const Text('OPEN BREAK BOARD'),
                ),
              ).animate().fadeIn().slideY(begin: 0.2),
            ],
          ],
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    BreaksCubit cubit,
    BreaksState state,
    BreakRecord? open,
    int perBreak,
  ) {
    if (open?.status == BreakStatus.pending) {
      return Row(
        children: [
          const Icon(Icons.front_hand_rounded, color: AppColors.warning)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .rotate(begin: -0.04, end: 0.04, duration: 500.ms),
          SizedBox(width: 10.w),
          Expanded(
            child: Text('Hand raised · waiting for the assistant', style: AppTypography.bodyMedium),
          ),
          TextButton(onPressed: () => cubit.cancelRequest(open!), child: const Text('WITHDRAW')),
        ],
      );
    }
    if (open?.status == BreakStatus.active) {
      final ends = open!.endsAt;
      final left = ends == null ? 0 : ends.difference(DateTime.now()).inMinutes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            left > 0 ? '$left MIN LEFT' : 'BREAK TIME IS UP',
            style: AppTypography.number.copyWith(
              color: left > 0 ? AppColors.success : AppColors.danger,
            ),
          ),
          if (ends != null)
            Text(
              'Ends at ${DateX.time(ends)} · approved by ${open.decidedByName ?? '-'}',
              style: AppTypography.caption,
            ),
          SizedBox(height: 10.h),
          NeonButton(
            label: 'Back to work',
            icon: Icons.sports_rounded,
            height: 42.h,
            loading: state.busyId == open.id,
            onPressed: () => cubit.endBreak(open),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Text(
            'Raise your hand for a $perBreak-min break.\nNot allowed in your first or last hour.',
            style: AppTypography.caption,
          ),
        ),
        SizedBox(width: 12.w),
        Padding(
          padding: EdgeInsets.all(6.r),
          child: DiamondButton(
            icon: Icons.front_hand_rounded,
            tooltip: 'Raise hand',
            onPressed: state.busyId == 'self' ? null : cubit.raiseHand,
          ),
        ),
      ],
    );
  }
}
