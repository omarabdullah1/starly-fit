import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../targets/data/repositories/targets_repository.dart';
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
                        final isJoin = r.type == RequestType.coachJoin;
                        final isOnboarding = r.type == RequestType.coachOnboarding;
                        final approveText = isOnboarding
                            ? 'REVIEW & ACCEPT'
                            : isJoin
                            ? (r.status == RequestStatus.pendingMember && r.coachAccepted
                                  ? 'CHOOSE PAYMENT'
                                  : r.coachAccepted
                                  ? 'CONFIRM PAYMENT'
                                  : 'ACCEPT & SET PLAN')
                            : memberStep
                            ? 'JOIN GROUP'
                            : renewalStep
                            ? 'CONFIRM & ACTIVATE'
                            : 'APPROVE';
                        final rejectText = isJoin
                            ? 'DECLINE'
                            : memberStep
                            ? 'NO THANKS'
                            : 'DECLINE';
                        return RequestCard(
                          request: r,
                          canAct: RequestPolicy.canAct(r, viewer),
                          canCancel: RequestPolicy.canCancel(r, viewer),
                          canConvertToCash: RequestPolicy.canConvertInstaPayToCash(r, viewer),
                          busy: state.busyId == r.id,
                          approveLabel: approveText,
                          rejectLabel: rejectText,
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
    if (r.type == RequestType.coachJoin) {
      if (r.status == RequestStatus.pendingTrainer && !r.coachAccepted) {
        await _approveCoachJoinStage1(context, cubit, r, viewer);
      } else if (r.status == RequestStatus.pendingMember && r.coachAccepted) {
        await _memberSelectJoinPayment(context, cubit, r);
      } else if (r.status == RequestStatus.pendingTrainer && r.coachAccepted) {
        await _approveRenewal(
          context,
          cubit,
          r,
          viewer,
          title: 'CONFIRM JOIN PAYMENT',
        );
      }
      return;
    }
    if (r.type == RequestType.subscriptionRenewal) {
      await _approveRenewal(context, cubit, r, viewer);
      return;
    }
    if (r.type == RequestType.coachOnboarding) {
      await _approveCoachOnboarding(context, cubit, r, viewer);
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

  Future<void> _approveCoachJoinStage1(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer,
  ) async {
    final config = await getIt<TargetsRepository>().fetchAppConfig();
    if (!context.mounted) return;
    final trainingType = TrainingType.fromKey(r.sessionType);
    int sessions = 8;
    int discount = 0;
    final can15 = viewer.discount15Unlocked || viewer.role.isDirector;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final basePrice = config.priceFor(sessions, trainingType);
          final finalAmount = GymAppConfig.discounted(basePrice, discount);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20.w,
              20.h,
              20.w,
              MediaQuery.viewInsetsOf(ctx).bottom + 24.h,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ACCEPT MEMBER & SET PACKAGE', style: AppTypography.hudHeadline),
                  SizedBox(height: 4.h),
                  Text(
                    '${r.clientName ?? 'Member'} · ${trainingType.label}',
                    style: AppTypography.subtitle,
                  ),
                  SizedBox(height: 12.h),
                  Text('SELECT PACKAGE (SESSIONS)', style: AppTypography.hudLabel),
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 6.h,
                    children: [
                      for (final c in kPackageSessions)
                        ChoiceChip(
                          label: Text(
                            '$c Sessions · ${config.priceFor(c, trainingType).toStringAsFixed(0)} EGP',
                          ),
                          selected: sessions == c,
                          onSelected: (_) => setSheet(() => sessions = c),
                        ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Text('DISCOUNT TIER', style: AppTypography.hudLabel),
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
                            setSheet(() => discount = d);
                          },
                        ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  HudCard(
                    highlighted: true,
                    child: Row(
                      children: [
                        Text('TOTAL DUE', style: AppTypography.hudLabel),
                        const Spacer(),
                        Text(
                          '${finalAmount.toStringAsFixed(0)} EGP',
                          style: AppTypography.number.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  NeonButton(
                    label: 'Accept & Send to Member',
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (confirmed == true) {
      await cubit.decide(
        r,
        approve: true,
        packageSessions: sessions,
        packagePrice: config.priceFor(sessions, trainingType),
        discountPct: discount,
      );
    }
  }

  Future<void> _memberSelectJoinPayment(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
  ) async {
    final config = await getIt<TargetsRepository>().fetchAppConfig();
    if (!context.mounted) return;
    final picker = ImagePicker();
    PaymentMethod method = PaymentMethod.cash;
    Uint8List? receiptBytes;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final due = r.finalAmount ?? r.packagePrice ?? 0;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20.w,
              20.h,
              20.w,
              MediaQuery.viewInsetsOf(ctx).bottom + 24.h,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('CHOOSE PAYMENT METHOD', style: AppTypography.hudHeadline),
                  SizedBox(height: 4.h),
                  Text(
                    'Coach ${r.trainerName ?? '-'} accepted · ${r.packageSessions ?? 0} sessions · ${due.toStringAsFixed(0)} EGP',
                    style: AppTypography.subtitle,
                  ),
                  SizedBox(height: 14.h),
                  for (final m in PaymentMethod.values)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: HudCard(
                        highlighted: method == m,
                        onTap: () => setSheet(() => method = m),
                        padding: EdgeInsets.all(12.r),
                        child: Row(
                          children: [
                            Icon(
                              switch (m) {
                                PaymentMethod.cash => Icons.payments_rounded,
                                PaymentMethod.instapay => Icons.account_balance_wallet_rounded,
                              },
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(m.label, style: AppTypography.title.copyWith(fontSize: 15)),
                                  Text(
                                    switch (m) {
                                      PaymentMethod.cash =>
                                        'Pay in cash & your coach confirms',
                                      PaymentMethod.instapay =>
                                        'Pay via InstaPay link & upload screenshot',
                                    },
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                            if (method == m)
                              const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                            else
                              const Icon(
                                Icons.radio_button_unchecked_rounded,
                                color: AppColors.textHint,
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (method == PaymentMethod.instapay) ...[
                    SizedBox(height: 6.h),
                    HudCard(
                      highlighted: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('DIRECTOR INSTAPAY ACCOUNT', style: AppTypography.hudLabel),
                          SizedBox(height: 4.h),
                          if (config.instapayAccountName.isNotEmpty)
                            Text(config.instapayAccountName, style: AppTypography.title),
                          Text(
                            config.instapayLink.isEmpty
                                ? 'Link not configured yet. Ask your Director.'
                                : config.instapayLink,
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.primary),
                          ),
                          SizedBox(height: 10.h),
                          NeonButton(
                            label: 'Open InstaPay Link',
                            icon: Icons.open_in_new_rounded,
                            variant: NeonVariant.ghost,
                            onPressed: () async {
                              final raw = config.instapayLink.trim();
                              if (raw.isEmpty) {
                                showHudSnack(
                                  ctx,
                                  'InstaPay link not configured by Director yet.',
                                  error: true,
                                );
                                return;
                              }
                              final uri = Uri.tryParse(
                                raw.startsWith('http') ? raw : 'https://$raw',
                              );
                              if (uri == null ||
                                  !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
                                if (ctx.mounted) {
                                  showHudSnack(ctx, 'Could not open InstaPay link.', error: true);
                                }
                              }
                            },
                          ),
                          SizedBox(height: 10.h),
                          if (receiptBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10.r),
                              child: Image.memory(
                                receiptBytes!,
                                height: 150.h,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            SizedBox(height: 8.h),
                          ],
                          NeonButton(
                            label: receiptBytes == null
                                ? 'Upload InstaPay Screenshot'
                                : 'Change Screenshot',
                            icon: Icons.add_photo_alternate_rounded,
                            variant: NeonVariant.ghost,
                            onPressed: () async {
                              final file = await picker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 80,
                              );
                              if (file == null) return;
                              final bytes = await file.readAsBytes();
                              setSheet(() => receiptBytes = bytes);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: 14.h),
                  NeonButton(
                    label: 'Confirm Payment Selection',
                    icon: Icons.send_rounded,
                    onPressed: () {
                      if (method == PaymentMethod.instapay && receiptBytes == null) {
                        showHudSnack(
                          ctx,
                          'Please upload your InstaPay transfer screenshot.',
                          error: true,
                        );
                        return;
                      }
                      Navigator.pop(ctx, true);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (confirmed == true) {
      await cubit.submitJoinPayment(
        request: r,
        paymentMethod: method,
        receiptBytes: receiptBytes,
      );
    }
  }

  Future<void> _approveRenewal(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer, {
    String title = 'CONFIRM RENEWAL',
  }) async {
    int discount = r.discountPct;
    final can15 = viewer.discount15Unlocked || viewer.role.isDirector;
    final basePrice = r.packagePrice ?? 0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final finalAmount = GymAppConfig.discounted(basePrice, discount);
          return AlertDialog(
            title: Text(title, style: AppTypography.hudTitle),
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

  Future<void> _approveCoachOnboarding(
    BuildContext context,
    RequestsCubit cubit,
    AppRequest r,
    AppUser viewer,
  ) async {
    final targetId = r.targetUserId ?? r.createdById;
    final applicant = await getIt<TeamRepository>().getUser(targetId);
    if (!context.mounted) return;

    var selectedShift = ShiftType.fromKey(r.requestedShift);
    final allowedRoles = [
      UserRole.trainer,
      UserRole.assistant,
      if (viewer.role.isDirector) UserRole.fitnessManager,
    ];
    var selectedRole = applicant != null && allowedRoles.contains(applicant.role)
        ? applicant.role
        : UserRole.trainer;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            20.h,
            20.w,
            MediaQuery.viewInsetsOf(ctx).bottom + 24.h,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('REVIEW NEW COACH', style: AppTypography.hudHeadline),
                SizedBox(height: 6.h),
                HudCard(
                  padding: EdgeInsets.all(12.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        applicant?.name ?? r.targetUserName ?? r.createdByName,
                        style: AppTypography.title,
                      ),
                      SizedBox(height: 4.h),
                      if (applicant?.email != null)
                        Text('Login: ${applicant!.email}', style: AppTypography.caption),
                      if (applicant?.phone != null)
                        Text('Phone: ${applicant!.phone}', style: AppTypography.caption),
                      if (applicant != null)
                        Text('Gender: ${applicant.gender.label}', style: AppTypography.caption),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                Text('ASSIGN ROLE', style: AppTypography.hudLabel),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 8.w,
                  children: [
                    for (final role in allowedRoles)
                      ChoiceChip(
                        label: Text(role.label),
                        selected: selectedRole == role,
                        onSelected: (_) => setSheet(() => selectedRole = role),
                      ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text('CONFIRM SHIFT', style: AppTypography.hudLabel),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 8.w,
                  children: [
                    for (final s in ShiftType.values)
                      ChoiceChip(
                        label: Text('${s.label} (${s.rangeLabel})'),
                        selected: selectedShift == s,
                        onSelected: (_) => setSheet(() => selectedShift = s),
                      ),
                  ],
                ),
                SizedBox(height: 16.h),
                NeonButton(
                  label: 'Accept & Activate Coach',
                  icon: Icons.verified_user_rounded,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed == true) {
      final days = r.requestedDays.isEmpty ? const [1, 2, 3, 4, 6, 7] : r.requestedDays;
      await cubit.decide(
        r,
        approve: true,
        approvedRole: selectedRole,
        approvedSchedule: WorkSchedule(
          days: days,
          shiftType: selectedShift,
          startHour: selectedShift.minHour,
          endHour: selectedShift.maxHour,
        ),
      );
    }
  }

  Future<void> _reject(BuildContext context, RequestsCubit cubit, AppRequest r) async {
    if (r.status == RequestStatus.pendingMember && r.type != RequestType.coachJoin) {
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
