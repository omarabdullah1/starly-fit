import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../data/models/app_request.dart';

/// Request with its approval chain timeline and actions.
class RequestCard extends StatefulWidget {
  const RequestCard({
    super.key,
    required this.request,
    this.canAct = false,
    this.canCancel = false,
    this.busy = false,
    this.onApprove,
    this.onReject,
    this.onCancel,
  });

  final AppRequest request;
  final bool canAct;
  final bool canCancel;
  final bool busy;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onCancel;

  @override
  State<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<RequestCard> {
  bool _expanded = false;

  Color get _statusColor => switch (widget.request.status) {
    RequestStatus.approved => AppColors.success,
    RequestStatus.rejected => AppColors.danger,
    RequestStatus.cancelled => AppColors.textHint,
    _ => AppColors.warning,
  };

  IconData get _icon => switch (widget.request.type) {
    RequestType.offDayBooking => Icons.event_repeat_rounded,
    RequestType.leave => Icons.beach_access_rounded,
    RequestType.transfer => Icons.swap_horiz_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return HudCard(
      highlighted: widget.canAct,
      onTap: () => setState(() => _expanded = !_expanded),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(14.r),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38.r,
                  height: 38.r,
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(_icon, color: _statusColor, size: 20.r),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.type.label.toUpperCase(),
                        style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                      ),
                      SizedBox(height: 2.h),
                      Text(r.title, style: AppTypography.label.copyWith(fontSize: 14)),
                      SizedBox(height: 2.h),
                      Text(r.subtitle, style: AppTypography.caption),
                      if (r.type == RequestType.offDayBooking) ...[
                        SizedBox(height: 2.h),
                        Text(
                          'Coach: ${r.trainerName ?? '-'}'
                          '${r.coverTrainerName != null ? ' · Cover: ${r.coverTrainerName}' : ''}',
                          style: AppTypography.caption,
                        ),
                      ],
                      if (r.breakApproverName != null)
                        Text(
                          'Break approver: ${r.breakApproverName}',
                          style: AppTypography.caption,
                        ),
                    ],
                  ),
                ),
                HudBadge(text: r.status.label, color: _statusColor),
              ],
            ),
          ),
          if (r.reason != null && r.reason!.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(64.w, 0, 14.w, 10.h),
              child: Text('“${r.reason}”', style: AppTypography.bodyMedium),
            ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 14.w, 12.h),
              child: Column(
                children: [
                  for (var i = 0; i < r.history.length; i++)
                    _TimelineRow(event: r.history[i], last: i == r.history.length - 1),
                ],
              ),
            ),
          ),
          if (widget.canAct || widget.canCancel) ...[
            const Divider(),
            if (widget.busy)
              Padding(padding: EdgeInsets.all(12.r), child: const LoadingView())
            else
              Row(
                children: [
                  if (widget.canCancel)
                    Expanded(
                      child: TextButton(
                        onPressed: widget.onCancel,
                        style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
                        child: const Text('CANCEL REQUEST'),
                      ),
                    ),
                  if (widget.canAct) ...[
                    Expanded(
                      child: TextButton(
                        onPressed: widget.onReject,
                        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                        child: const Text('DECLINE'),
                      ),
                    ),
                    Container(width: 1, height: 36.h, color: AppColors.border),
                    Expanded(
                      child: TextButton(onPressed: widget.onApprove, child: const Text('APPROVE')),
                    ),
                  ],
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.last});

  final RequestEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 9,
                height: 9,
                margin: EdgeInsets.only(top: 4.h),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: AppColors.glow, blurRadius: 6)],
                ),
              ),
              if (!last) Expanded(child: Container(width: 1.5, color: AppColors.primaryMuted)),
            ],
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${event.action} · ${event.byName}', style: AppTypography.label),
                  Text(
                    '${event.role} · ${DateX.short(event.at)} ${DateX.time(event.at)}',
                    style: AppTypography.caption,
                  ),
                  if (event.note != null) Text(event.note!, style: AppTypography.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
