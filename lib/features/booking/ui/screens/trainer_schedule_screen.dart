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
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../breaks/ui/widgets/break_panel.dart';
import '../../logic/trainer_schedule_cubit.dart';
import '../../logic/trainer_schedule_state.dart';
import '../widgets/day_strip.dart';
import '../widgets/session_card.dart';

/// Trainer home: break panel + day agenda with booked hours.
class TrainerScheduleScreen extends StatelessWidget {
  const TrainerScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = getIt<SessionStore>();
    return BlocConsumer<TrainerScheduleCubit, TrainerScheduleState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!);
        context.read<TrainerScheduleCubit>().clearMessage();
      },
      builder: (context, state) {
        final cubit = context.read<TrainerScheduleCubit>();
        final trainer = session.user;
        final daySessions = state.daySessions;
        final booked = daySessions.fold<int>(0, (a, s) => a + s.clientIds.length);

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'HI. ${trainer?.firstName.toUpperCase() ?? 'COACH'}',
                            style: AppTypography.hudHeadline,
                          ),
                        ),
                        if (trainer != null)
                          IconButton(
                            tooltip: 'My sessions history',
                            onPressed: () => context.push(
                              AppRoutes.trainerHistoryPath(trainer.uid),
                              extra: 'My sessions',
                            ),
                            icon: const Icon(Icons.history_rounded, color: AppColors.primary),
                          ),
                      ],
                    ),
                    Text(DateX.pretty(DateTime.now()), style: AppTypography.caption),
                    SizedBox(height: 12.h),
                    const BreakPanel().hudIn(0),
                    SizedBox(height: 14.h),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: DayStrip(
                days: state.days,
                selected: state.selectedDay,
                onSelect: cubit.selectDay,
                isOff: (d) => trainer?.isOffOn(d, DateX.dayKey(d)) ?? false,
                dotCount: state.sessionsOn,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: SectionHeader(
                  title: DateX.isTodayLabel(state.selectedDay),
                  trailing: '${daySessions.length} hrs · $booked members',
                ),
              ),
            ),
            if (state.status.isLoading)
              const SliverFillRemaining(child: LoadingView())
            else if (daySessions.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'No sessions',
                  message:
                      trainer != null &&
                          trainer.isOffOn(state.selectedDay, DateX.dayKey(state.selectedDay))
                      ? 'Day off. Members can still request cover sessions.'
                      : 'Members will appear here once they book.',
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 120.h),
                sliver: SliverList.separated(
                  itemCount: daySessions.length,
                  separatorBuilder: (_, _) => SizedBox(height: 10.h),
                  itemBuilder: (context, i) {
                    final s = daySessions[i];
                    return SessionCard(
                      session: s,
                      busy: state.busySessionId == s.id,
                      onComplete: (attended) => cubit.complete(s, attended),
                      onRemove: (id) => cubit.removeMember(s, id),
                    ).hudIn(i);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}
