import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/app_request.dart';
import '../../data/models/request_policy.dart';
import '../../logic/requests_cubit.dart';
import '../../logic/requests_state.dart';
import '../widgets/request_card.dart';

/// Requests for every role: NEEDS ME · ONGOING · HISTORY.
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
                    options: [
                      'Needs me (${cubit.actionable.length})',
                      'Ongoing (${cubit.ongoing.length})',
                      'History',
                    ],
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
                      title: switch (state.tab) {
                        0 => 'All clear',
                        1 => 'Nothing in progress',
                        _ => 'No history yet',
                      },
                      message: state.tab == 0 ? 'No requests are waiting for you.' : null,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 120.h),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => SizedBox(height: 10.h),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        final memberStep = r.status == RequestStatus.pendingMember;
                        final renewalStep = r.type == RequestType.subscriptionRenewal;
                        return RequestCard(
                          request: r,
                          canAct: RequestPolicy.canAct(r, viewer),
                          canCancel: RequestPolicy.canCancel(r, viewer),
                          canConvertToCash: RequestPolicy.canConvertInstaPayToCash(r, viewer),
                          busy: state.busyId == r.id,
                          approveLabel: memberStep
                              ? 'JOIN GROUP'
                              : renewalStep
                              ? 'CONFIRM & ACTIVATE'
                              : 'APPROVE',
                          rejectLabel: memberStep ? 'NO THANKS' : 'DECLINE',
                          onApprove: () => _approve(context, cubit, r, viewer),
                          onReject: () => _reject(context, cubit, r),
                          onConvertToCash: () => _convertToCash(context, cubit, r),
                          onCancel: () async {
                            final ok = await confirmHud(
                              context,
                              title: 'Cancel request',
                              message: r.holdSessionId != null
                                  ? 'The held hour will be released.'
                                  : 'Withdraw this request?',
                              confirm: 'Cancel request',
                              danger: true,
                            );
                            if (ok) await cubit.cancel(r);
                          },
                        ).hudIn(i);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  String _when(AppRequest r) => r.dayKey == null
      ? ''
      : '${DateX.pretty(DateX.parseDay(r.dayKey!))} · ${DateX.hourRange(r.hour ?? 0)}';

  Future<void> _convertToCash(BuildContext context, RequestsCubit cubit, AppRequest r) async {
    final ok = await confirmHud(
      context,
      title: 'Convert to Cash',
      message:
          'Reject InstaPay payment for ${r.clientName ?? 'this member'} and switch this renewal to Cash?',
      confirm: 'Convert to Cash',
    );
    if (ok) await cubit.convertInstaPayToCash(r);
  }

  Future<void> _approve(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer,
  ) async {
    if (r.type == RequestType.subscriptionRenewal) {
      await _approveRenewal(context, cubit, r, viewer);
      return;
    }

    switch (r.status) {
      case RequestStatus.pendingTrainer:
        final cover = await _pickCover(context, viewer, r);
        if (cover == null) return;
        await cubit.decide(r, approve: true, coverTrainer: cover);
        return;
      case RequestStatus.pendingMember:
        final ok = await confirmHud(
          context,
          title: 'Join the group?',
          message:
              '${r.coverTrainerName ?? 'The cover trainer'} already has a group at '
              '${_when(r)}. Join it as a group session?',
          confirm: 'Join group',
        );
        if (ok) await cubit.decide(r, approve: true);
        return;
      case RequestStatus.pendingCover:
        final ok = await confirmHud(
          context,
          title: 'Cover this session',
          message:
              'You will train ${r.clientName ?? 'the member'} at ${_when(r)}'
              '${r.joinsGroup ? ' in your group' : ''}. The hour is held for them until the '
              'manager decides.',
          confirm: 'Accept',
        );
        if (ok) await cubit.decide(r, approve: true);
        return;
      default:
        final finalStep = RequestPolicy.next(r, viewer, approve: true) == RequestStatus.approved;
        final ok = await confirmHud(
          context,
          title: finalStep ? 'Final approval' : 'Approve & forward',
          message: finalStep
              ? r.type == RequestType.offDayBooking
                    ? 'Books ${r.clientName ?? 'the member'} with ${r.coverTrainerName} at ${_when(r)}.'
                    : 'This completes the request.'
              : 'The request will move to the next approver.',
          confirm: 'Approve',
        );
        if (ok) await cubit.decide(r, approve: true);
    }
  }

  Future<void> _approveRenewal(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer,
  ) async {
    int discount = r.discountPct;
    final can15 = viewer.discount15Unlocked || viewer.role.isDirector;
    final basePrice = r.packagePrice ?? 0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final finalAmount = GymAppConfig.discounted(basePrice, discount);
          return AlertDialog(
            title: Text('CONFIRM RENEWAL', style: AppTypography.hudTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.clientName ?? 'Member'} · ${r.packageSessions ?? 0} sessions (${r.paymentMethod?.toUpperCase() ?? 'CASH'})',
                  style: AppTypography.bodyMedium,
                ),
                SizedBox(height: 12.h),
                Text('APPLY DISCOUNT', style: AppTypography.hudLabel),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  children: [
                    for (final d in kDiscountTiers)
                      ChoiceChip(
                        label: Text(d == 15 && !can15 ? '15% 🔒' : '$d%'),
                        selected: discount == d,
                        onSelected: (_) async {
                          if (d == 15 && !can15) {
                            await cubit.createDiscountUnlock();
                            return;
                          }
                          setDlg(() => discount = d);
                        },
                      ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  'Final Amount: ${finalAmount.toStringAsFixed(0)} EGP (counts toward target)',
                  style: AppTypography.label.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('CONFIRM')),
            ],
          );
        },
      ),
    );
    if (confirmed == true) {
      await cubit.decide(r, approve: true, discountPct: discount);
    }
  }

  Future<void> _reject(BuildContext context, RequestsCubit cubit, AppRequest r) async {
    if (r.status == RequestStatus.pendingMember) {
      final ok = await confirmHud(
        context,
        title: 'Decline the group',
        message: 'The request will be cancelled.',
        confirm: 'Decline',
        danger: true,
      );
      if (ok) await cubit.decide(r, approve: false);
      return;
    }
    final note = TextEditingController();
    final coverStep = r.status == RequestStatus.pendingCover;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(coverStep ? "CAN'T COVER" : 'DECLINE REQUEST', style: AppTypography.hudTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (coverStep)
              Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: Text(
                  'It goes back to ${r.trainerName ?? 'the trainer'} to pick another cover.',
                  style: AppTypography.caption,
                ),
              ),
            TextField(
              controller: note,
              decoration: const InputDecoration(hintText: 'Reason (shown to the requester)'),
            ),
          ],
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
    final text = note.text.trim();
    note.dispose();
    if (ok == true) await cubit.decide(r, approve: false, note: text.isEmpty ? null : text);
  }

  Future<AppUser?> _pickCover(BuildContext context, AppUser trainer, AppRequest r) async {
    final crew = await getIt<TeamRepository>().fetchCrew(branchId: trainer.branchId);
    final trainers = crew.where((u) => u.role.isTrainer && u.uid != trainer.uid).toList();
    final preferred = trainers.where((t) => trainer.coverTrainerIds.contains(t.uid)).toList();
    final options = preferred.isEmpty ? trainers : preferred;
    final booking = getIt<BookingRepository>();
    final slots = <String, TrainingSession?>{};
    if (r.dayKey != null && r.hour != null) {
      await Future.wait(
        options.map((t) async => slots[t.uid] = await booking.getSlot(t.uid, r.dayKey!, r.hour!)),
      );
    }
    if (!context.mounted) return null;
    if (options.isEmpty) {
      showHudSnack(context, 'No other trainers in your branch', error: true);
      return null;
    }
    final memberIsOneToOne = r.sessionType != TrainingType.group.key;
    final day = r.dayKey == null ? null : DateX.parseDay(r.dayKey!);

    (String, Color, bool) availability(AppUser t) {
      final s = slots[t.uid];
      if (s != null && s.clientIds.contains(r.clientId)) {
        return ('Already booked with this member', AppColors.success, true);
      }
      if (s != null && s.type == TrainingType.oneToOne) {
        return ('Busy · 1:1 session', AppColors.danger, false);
      }
      if (s != null && s.isFull) return ('Busy · group full', AppColors.danger, false);
      if (s != null) {
        return (
          'Group ${s.clientIds.length}/${s.capacity}'
              '${memberIsOneToOne ? ' · member will be asked to join' : ''}',
          AppColors.violet,
          true,
        );
      }
      if (day != null && r.dayKey != null && t.isOffOn(day, r.dayKey!)) {
        return ('Free · also off that day', AppColors.warning, true);
      }
      return ('Free', AppColors.success, true);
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
                '${_when(r)} · ${preferred.isEmpty ? 'all branch trainers' : 'your cover list'}',
                style: AppTypography.caption,
              ),
              SizedBox(height: 12.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 340.h),
                child: RadioGroup<String>(
                  groupValue: picked?.uid,
                  onChanged: (id) =>
                      setSheet(() => picked = options.firstWhere((t) => t.uid == id)),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final t in options)
                        Builder(
                          builder: (context) {
                            final (label, color, ok) = availability(t);
                            return RadioListTile<String>(
                              value: t.uid,
                              enabled: ok,
                              activeColor: AppColors.primary,
                              contentPadding: EdgeInsets.zero,
                              title: Text(t.name, style: AppTypography.body),
                              subtitle: Text(
                                label,
                                style: AppTypography.caption.copyWith(color: color),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              NeonButton(
                label: 'Send to cover',
                onPressed: picked == null ? null : () => Navigator.pop(context, picked),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
