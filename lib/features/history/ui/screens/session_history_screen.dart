import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../logic/session_history_cubit.dart';
import '../../logic/session_history_state.dart';
import '../widgets/history_body.dart';

/// Arguments for the member history route.
class MemberHistoryArgs {
  const MemberHistoryArgs({required this.name, this.ownTrainerId});

  final String name;
  final String? ownTrainerId;
}

/// Sessions history + counts for a trainer, a member or the branch.
class SessionHistoryScreen extends StatelessWidget {
  const SessionHistoryScreen({
    super.key,
    required this.scope,
    this.targetId,
    this.title,
    this.ownTrainerId,
  });

  final HistoryScope scope;
  final String? targetId;
  final String? title;
  final String? ownTrainerId;

  @override
  Widget build(BuildContext context) {
    final viewer = getIt<SessionStore>().requireUser;
    return BlocProvider(
      create: (_) => SessionHistoryCubit(
        booking: getIt<BookingRepository>(),
        team: getIt<TeamRepository>(),
        scope: scope,
        targetId: targetId,
        branchId: viewer.role.isDirector ? null : viewer.branchId,
        canSwitchBranch: viewer.role.isDirector,
      ),
      child: HudScaffold(
        title: title ?? 'Sessions',
        body: BlocBuilder<SessionHistoryCubit, SessionHistoryState>(
          builder: (context, state) {
            final cubit = context.read<SessionHistoryCubit>();
            if (state.status.isLoading && state.sessions.isEmpty) return const LoadingView();
            if (state.status == ViewStatus.failure) {
              return ErrorView(
                message: state.error ?? 'Failed',
                onRetry: scope == HistoryScope.branch ? cubit.loadBranch : null,
              );
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 40.h),
              children: [
                if (scope == HistoryScope.branch && state.branches.isNotEmpty) ...[
                  HudChipBar(
                    padding: EdgeInsets.zero,
                    options: ['All branches', ...state.branches.map((b) => b.name)],
                    selected: state.branchId == null
                        ? 0
                        : state.branches.indexWhere((b) => b.id == state.branchId) + 1,
                    onChanged: (i) => cubit.setBranch(i == 0 ? null : state.branches[i - 1].id),
                  ),
                  SizedBox(height: 10.h),
                ],
                if (state.status == ViewStatus.loading) const LinearProgressIndicator(minHeight: 2),
                HistoryBody(
                  scope: scope,
                  sessions: state.sessions,
                  period: state.period,
                  onPeriod: cubit.setPeriod,
                  clientId: scope == HistoryScope.member ? targetId : null,
                  ownTrainerId: ownTrainerId,
                  trainerNames: state.trainerNames,
                  showSessions: scope != HistoryScope.branch,
                  onPersonTap: switch (scope) {
                    HistoryScope.branch => (p) => context.push(
                      AppRoutes.trainerHistoryPath(p.id),
                      extra: p.name,
                    ),
                    HistoryScope.trainer => (p) => context.push(AppRoutes.clientDetails(p.id)),
                    HistoryScope.member => null,
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
