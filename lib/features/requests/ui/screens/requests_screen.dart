import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/app_request.dart';
import '../../data/models/request_policy.dart';
import '../../logic/requests_cubit.dart';
import '../../logic/requests_state.dart';
import '../widgets/request_card.dart';

/// Approval inbox: NEEDS ME · MINE · ALL.
class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = getIt<SessionStore>();
    return BlocConsumer<RequestsCubit, RequestsState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<RequestsCubit>().clearMessage();
      },
      builder: (context, state) {
        final cubit = context.read<RequestsCubit>();
        final viewer = session.requireUser;
        final list = cubit.visible;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('REQUESTS', style: AppTypography.hudHeadline),
                  SizedBox(height: 10.h),
                  HudToggle(
                    options: ['Needs me (${cubit.actionable.length})', 'Mine', 'All'],
                    selected: state.tab,
                    onChanged: cubit.setTab,
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.status.isLoading
                  ? const LoadingView()
                  : state.status == ViewStatus.failure
                  ? ErrorView(message: state.error ?? 'Failed')
                  : list.isEmpty
                  ? EmptyState(
                      icon: Icons.inbox_outlined,
                      title: state.tab == 0 ? 'All clear' : 'Nothing here',
                      message: state.tab == 0 ? 'No requests are waiting for you.' : null,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 120.h),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => SizedBox(height: 10.h),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        return RequestCard(
                          request: r,
                          canAct: RequestPolicy.canAct(r, viewer),
                          canCancel: RequestPolicy.canCancel(r, viewer),
                          busy: state.busyId == r.id,
                          onApprove: () => _approve(context, cubit, r, viewer),
                          onReject: () => _reject(context, cubit, r),
                          onCancel: () => cubit.cancel(r),
                        ).hudIn(i);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _approve(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer,
  ) async {
    if (r.status == RequestStatus.pendingTrainer) {
      final cover = await _pickCover(context, viewer);
      if (cover == null) return;
      await cubit.decide(r, approve: true, coverTrainer: cover);
      return;
    }
    final finalStep = RequestPolicy.next(r, viewer, approve: true) == RequestStatus.approved;
    if (!context.mounted) return;
    final ok = await confirmHud(
      context,
      title: finalStep ? 'Final approval' : 'Approve & forward',
      message: finalStep
          ? 'This completes the request${r.type == RequestType.offDayBooking ? ' and books the session with ${r.coverTrainerName}' : ''}.'
          : 'The request will move to the next approver.',
      confirm: 'Approve',
    );
    if (ok) await cubit.decide(r, approve: true);
  }

  Future<void> _reject(BuildContext context, RequestsCubit cubit, AppRequest r) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('DECLINE REQUEST', style: AppTypography.hudTitle),
        content: TextField(
          controller: note,
          decoration: const InputDecoration(hintText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('BACK')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('DECLINE'),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.decide(r, approve: false, note: note.text);
    note.dispose();
  }

  /// Trainer picks who covers the session from their cover list
  /// (falls back to every trainer in the branch).
  Future<AppUser?> _pickCover(BuildContext context, AppUser trainer) async {
    final crew = await getIt<TeamRepository>().fetchCrew(branchId: trainer.branchId);
    final trainers = crew.where((u) => u.role.isTrainer && u.uid != trainer.uid).toList();
    final preferred = trainers.where((t) => trainer.coverTrainerIds.contains(t.uid)).toList();
    final options = preferred.isEmpty ? trainers : preferred;
    if (!context.mounted) return null;
    if (options.isEmpty) {
      showHudSnack(context, 'No other trainers in your branch', error: true);
      return null;
    }
    AppUser? picked;
    return showModalBottomSheet<AppUser>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CHOOSE COVER', style: AppTypography.hudHeadline),
              Text(
                preferred.isEmpty
                    ? 'No cover list set — showing all branch trainers.'
                    : 'From your cover list.',
                style: AppTypography.caption,
              ),
              SizedBox(height: 12.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 320.h),
                child: RadioGroup<String>(
                  groupValue: picked?.uid,
                  onChanged: (id) =>
                      setSheet(() => picked = options.firstWhere((t) => t.uid == id)),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final t in options)
                        RadioListTile<String>(
                          value: t.uid,
                          activeColor: AppColors.primary,
                          contentPadding: EdgeInsets.zero,
                          title: Text(t.name, style: AppTypography.body),
                          subtitle: Text(
                            t.schedule.days.length == 7
                                ? 'Works every day'
                                : 'Shift ${t.schedule.startHour}:00–${t.schedule.endHour}:00',
                            style: AppTypography.caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              NeonButton(
                label: 'Approve with cover',
                onPressed: picked == null ? null : () => Navigator.pop(context, picked),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
