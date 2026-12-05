import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../clients/data/models/client.dart';
import '../../data/models/hour_slot.dart';
import '../../logic/member_booking_cubit.dart';
import '../../logic/member_booking_state.dart';
import '../widgets/day_strip.dart';
import '../widgets/hour_slot_tile.dart';

/// Member calendar: pick a day, then an hour box. Free hours book directly,
/// group hours can be joined (max 5), off days send an approval request.
class MemberBookingScreen extends StatelessWidget {
  const MemberBookingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MemberBookingCubit, MemberBookingState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<MemberBookingCubit>().clearMessage();
      },
      builder: (context, state) {
        if (state.status.isLoading) return const LoadingView();
        if (state.status == ViewStatus.failure) {
          return ErrorView(message: state.error ?? 'Unable to load calendar');
        }
        final cubit = context.read<MemberBookingCubit>();
        final trainer = state.trainer;
        final off = cubit.selectedIsOffDay;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 4.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('BOOK A SESSION', style: AppTypography.hudHeadline),
                    if (state.trainers.length > 1) ...[
                      SizedBox(height: 8.h),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final t in state.trainers)
                              Padding(
                                padding: EdgeInsets.only(right: 8.w),
                                child: ChoiceChip(
                                  label: Text(
                                    'Coach ${t.firstName}',
                                    style: AppTypography.label.copyWith(
                                      color: t.uid == trainer?.uid
                                          ? AppColors.onPrimary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  selected: t.uid == trainer?.uid,
                                  selectedColor: AppColors.primary,
                                  backgroundColor: AppColors.surface,
                                  onSelected: (_) => cubit.selectTrainer(t.uid),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (trainer != null)
                      Text(
                        'Coach ${trainer.name} · ${DateX.hourLabel(trainer.schedule.startHour)}–${DateX.hourLabel(trainer.schedule.endHour)}',
                        style: AppTypography.caption,
                      ),
                    SizedBox(height: 10.h),
                    const _Legend(),
                  ],
                ),
              ),
            ),
            if (trainer == null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.all(24.r),
                  child: const EmptyState(
                    icon: Icons.qr_code_scanner_rounded,
                    title: 'No active coaches yet',
                    message:
                        'Scan a coach QR from your Home tab, wait for their acceptance, and complete payment to start booking.',
                  ),
                ),
              )
            else ...[
            SliverToBoxAdapter(
              child: DayStrip(
                days: state.days,
                selected: state.selectedDay,
                onSelect: cubit.selectDay,
                isOff: (d) => trainer.isOffOn(d, DateX.dayKey(d)),
                dotCount: (d) {
                  final key = DateX.dayKey(d);
                  final mine = state.mySessions.where(
                    (s) => s.dayKey == key && s.isActive && s.clientIds.contains(state.client?.id),
                  );
                  final requested = state.pendingRequests.where((r) => r.dayKey == key);
                  return mine.length + requested.length;
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 8.h),
                child: off
                    ? HudNotice(
                        icon: Icons.beach_access_rounded,
                        color: AppColors.warning,
                        title: 'Coach day off',
                        message:
                            'Tap an hour to request a session. Your coach picks a cover trainer and the crew approves.',
                      )
                    : Text(
                        DateX.pretty(state.selectedDay).toUpperCase(),
                        style: AppTypography.hudTitle,
                      ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 120.h),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10.h,
                  crossAxisSpacing: 10.w,
                  childAspectRatio: 1.05,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final slot = state.slots[i];
                  return HourSlotTile(
                    slot: slot,
                    ownTrainerId: trainer.uid,
                    clientId: state.client?.id,
                    busy: state.busyHour == slot.hour,
                    onTap: _tapHandler(context, state, slot),
                  ).hudIn(i);
                }, childCount: state.slots.length),
              ),
            ),
            ],
          ],
        );
      },
    );
  }

  VoidCallback? _tapHandler(BuildContext context, MemberBookingState state, HourSlot slot) {
    final cubit = context.read<MemberBookingCubit>();
    final client = state.client;
    if (client == null) return null;
    switch (slot.state) {
      case SlotState.free:
      case SlotState.groupOpen:
        return () => _showBookSheet(context, cubit, state, slot, client);
      case SlotState.mine:
        final held = slot.session!;
        if (held.isPendingFor(client.id)) {
          return () => showHudSnack(
            context,
            'Waiting for final approval with ${held.trainerName ?? 'the cover trainer'}. '
            'You can cancel it from Requests.',
          );
        }
        return () async {
          final ok = await confirmHud(
            context,
            title: 'Cancel booking',
            message: 'Free your spot at ${DateX.hourRange(slot.hour)}?',
            confirm: 'Cancel booking',
            danger: true,
          );
          if (ok) cubit.cancel(slot.session!);
        };
      case SlotState.offDay:
        return () => _showOffDaySheet(context, cubit, state, slot, client);
      case SlotState.requested:
        return () => showHudSnack(
          context,
          'Your request for this hour is in progress. Track it in Requests.',
        );
      case SlotState.taken:
      case SlotState.past:
        return null;
    }
  }

  Future<void> _showBookSheet(
    BuildContext context,
    MemberBookingCubit cubit,
    MemberBookingState state,
    HourSlot slot,
    Client client,
  ) async {
    final joining = slot.state == SlotState.groupOpen;
    final activeTid = state.trainer?.uid ?? '';
    final planType =
        (activeTid.isNotEmpty ? client.planFor(activeTid)?.trainingType : null) ??
        client.trainingType;
    final canChoose = !joining && planType == TrainingType.oneToOne;
    var type = joining ? TrainingType.group : planType;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(joining ? 'JOIN GROUP' : 'CONFIRM BOOKING', style: AppTypography.hudHeadline),
              SizedBox(height: 6.h),
              Text(
                '${DateX.pretty(state.selectedDay)} · ${DateX.hourRange(slot.hour)}',
                style: AppTypography.subtitle,
              ),
              if (joining) ...[
                SizedBox(height: 12.h),
                Text(
                  '${slot.booked} of ${slot.capacity} spots taken. You will train with the group.',
                  style: AppTypography.bodyMedium,
                ),
              ],
              if (canChoose) ...[
                SizedBox(height: 16.h),
                Text('SESSION TYPE', style: AppTypography.hudLabel),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    for (final t in TrainingType.values) ...[
                      Expanded(
                        child: _TypeOption(
                          type: t,
                          selected: type == t,
                          onTap: () => setSheet(() => type = t),
                        ),
                      ),
                      if (t != TrainingType.values.last) SizedBox(width: 10.w),
                    ],
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  type == TrainingType.oneToOne
                      ? 'The hour is reserved only for you.'
                      : 'Opens a group slot others can join (max ${TrainingType.groupCapacity}).',
                  style: AppTypography.caption,
                ),
              ],
              SizedBox(height: 22.h),
              NeonButton(
                label: joining ? 'Join group' : 'Book',
                icon: Icons.bolt_rounded,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) cubit.book(slot.hour, type);
  }

  Future<void> _showOffDaySheet(
    BuildContext context,
    MemberBookingCubit cubit,
    MemberBookingState state,
    HourSlot slot,
    Client client,
  ) async {
    final note = TextEditingController();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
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
            Text('REQUEST OFF-DAY SESSION', style: AppTypography.hudHeadline),
            SizedBox(height: 6.h),
            Text(
              '${DateX.pretty(state.selectedDay)} · ${DateX.hourRange(slot.hour)}',
              style: AppTypography.subtitle,
            ),
            SizedBox(height: 12.h),
            Text(
              'Flow: your coach approves & picks a cover trainer → assistant → manager (if required).',
              style: AppTypography.caption,
            ),
            SizedBox(height: 14.h),
            TextField(
              controller: note,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Note for your coach (optional)'),
            ),
            SizedBox(height: 18.h),
            NeonButton(
              label: 'Send request',
              icon: Icons.send_rounded,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      final activeTid = state.trainer?.uid ?? '';
      final planType =
          (activeTid.isNotEmpty ? client.planFor(activeTid)?.trainingType : null) ??
          client.trainingType;
      cubit.requestOffDay(slot.hour, planType, note.text.trim());
    }
    note.dispose();
  }
}

class _TypeOption extends StatelessWidget {
  const _TypeOption({required this.type, required this.selected, required this.onTap});

  final TrainingType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Column(
          children: [
            Icon(
              type == TrainingType.oneToOne ? Icons.person_rounded : Icons.groups_rounded,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            SizedBox(height: 4.h),
            Text(type.label.toUpperCase(), style: AppTypography.hudLabel),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c, String l) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        SizedBox(width: 4.w),
        Text(l, style: AppTypography.caption.copyWith(fontSize: 10.5)),
      ],
    );
    return Wrap(
      spacing: 12.w,
      runSpacing: 4.h,
      children: [
        dot(AppColors.primary, 'Free'),
        dot(AppColors.violet, 'Group open'),
        dot(AppColors.success, 'Yours'),
        dot(AppColors.textHint, 'Taken'),
        dot(AppColors.warning, 'Off day'),
      ],
    );
  }
}
