import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../clients/data/models/client.dart';
import '../../data/models/hour_slot.dart';

/// One hour box in the member calendar grid.
class HourSlotTile extends StatelessWidget {
  const HourSlotTile({
    super.key,
    required this.slot,
    required this.onTap,
    this.busy = false,
    this.ownTrainerId,
    this.clientId,
  });

  final HourSlot slot;
  final VoidCallback? onTap;
  final bool busy;

  /// Member's assigned trainer, to label off-day cover sessions.
  final String? ownTrainerId;

  /// Member viewing the calendar, to label held (pending) spots.
  final String? clientId;

  @override
  Widget build(BuildContext context) {
    final (color, label, icon) = switch (slot.state) {
      SlotState.free => (AppColors.primary, 'FREE', Icons.add_rounded),
      SlotState.groupOpen => (
        AppColors.violet,
        'GROUP ${slot.booked}/${slot.capacity}',
        Icons.group_add_rounded,
      ),
      SlotState.mine => (AppColors.success, 'BOOKED', Icons.check_circle_rounded),
      SlotState.taken => (
        AppColors.textHint,
        slot.type == TrainingType.group ? 'FULL' : 'RESERVED',
        Icons.lock_rounded,
      ),
      SlotState.past => (AppColors.textHint, 'PAST', Icons.history_rounded),
      SlotState.offDay => (AppColors.warning, 'REQUEST', Icons.outgoing_mail),
      SlotState.requested => (AppColors.warning, 'REQUESTED', Icons.hourglass_top_rounded),
    };
    final session = slot.session;
    final pending = session != null && clientId != null && session.isPendingFor(clientId!);
    final cover = ownTrainerId != null && slot.isCover(ownTrainerId!);
    final enabled = onTap != null && !busy;
    final dim = slot.state == SlotState.taken || slot.state == SlotState.past;

    return Opacity(
      opacity: dim ? 0.55 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10.r),
          onTap: enabled ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.all(10.r),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10.r),
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: dim ? 0.04 : 0.14),
                  AppColors.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: slot.state == SlotState.mine
                    ? color
                    : color.withValues(alpha: dim ? 0.2 : 0.45),
                width: slot.state == SlotState.mine ? 1.4 : 1,
              ),
              boxShadow: slot.state == SlotState.mine
                  ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 12)]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateX.hourLabel(slot.hour),
                        style: AppTypography.hudTitle.copyWith(fontSize: 15),
                      ),
                    ),
                    busy
                        ? SizedBox(
                            width: 14.r,
                            height: 14.r,
                            child: const CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(icon, size: 16.r, color: color),
                  ],
                ),
                const Spacer(),
                if (slot.state == SlotState.groupOpen ||
                    (slot.state == SlotState.mine && slot.type == TrainingType.group))
                  Padding(
                    padding: EdgeInsets.only(bottom: 4.h),
                    child: _CapacityDots(
                      booked: slot.booked,
                      capacity: slot.capacity,
                      color: color,
                    ),
                  ),
                Text(
                  slot.state == SlotState.mine && slot.type != null
                      ? '${pending ? 'PENDING' : 'BOOKED'} · ${slot.type!.short}'
                            '${cover ? ' · COVER' : ''}'
                      : label,
                  style: AppTypography.hudLabel.copyWith(color: color, fontSize: 10),
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CapacityDots extends StatelessWidget {
  const _CapacityDots({required this.booked, required this.capacity, required this.color});

  final int booked;
  final int capacity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < capacity; i++)
          Container(
            width: 9.r,
            height: 4.r,
            margin: EdgeInsets.only(right: 3.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: i < booked ? color : AppColors.borderBright,
            ),
          ),
      ],
    );
  }
}
