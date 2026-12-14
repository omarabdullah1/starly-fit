import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../data/models/app_request.dart';
import '../../data/models/request_policy.dart';

/// Request with its stage stepper, reasons-first transfer display, InstaPay
/// screenshot preview, Director convert-to-cash action, timeline & actions.
class RequestCard extends StatefulWidget {
  const RequestCard({
    super.key,
    required this.request,
    this.canAct = false,
    this.canCancel = false,
    this.canConvertToCash = false,
    this.busy = false,
    this.approveLabel = 'APPROVE',
    this.rejectLabel = 'DECLINE',
    this.onApprove,
    this.onReject,
    this.onConvertToCash,
    this.onCancel,
  });

  final AppRequest request;
  final bool canAct;
  final bool canCancel;
  final bool canConvertToCash;
  final bool busy;
  final String approveLabel;
  final String rejectLabel;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final VoidCallback? onConvertToCash;
  final VoidCallback? onCancel;

  @override
  State<RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<RequestCard> {
  bool _expanded = false;

  Color get _statusColor {
    final r = widget.request;
    if (r.type == RequestType.coachJoin &&
        r.status == RequestStatus.pendingMember &&
        r.coachAccepted) {
      return AppColors.success;
    }
    return switch (r.status) {
      RequestStatus.approved => AppColors.success,
      RequestStatus.rejected => AppColors.danger,
      RequestStatus.cancelled => AppColors.textHint,
      _ => AppColors.warning,
    };
  }

  IconData get _icon => switch (widget.request.type) {
    RequestType.coachJoin => Icons.person_add_alt_1_rounded,
    RequestType.offDayBooking => Icons.event_repeat_rounded,
    RequestType.leave => Icons.beach_access_rounded,
    RequestType.transfer || RequestType.clientTransfer => Icons.swap_horiz_rounded,
    RequestType.subscriptionRenewal => Icons.autorenew_rounded,
    RequestType.discountUnlock => Icons.percent_rounded,
    RequestType.scheduleChange => Icons.schedule_rounded,
    RequestType.coachOnboarding => Icons.badge_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final closedWithReason =
        (r.status == RequestStatus.cancelled || r.status == RequestStatus.rejected) &&
        r.cancelReason != null;
    final isTransferReasonsFirst =
        r.type == RequestType.clientTransfer && r.reason != null && r.reason!.isNotEmpty;
    final tapSelectsPayment =
        widget.canAct &&
        r.type == RequestType.coachJoin &&
        r.status == RequestStatus.pendingMember &&
        r.coachAccepted &&
        widget.onApprove != null;

    return HudCard(
      highlighted: widget.canAct || widget.canConvertToCash,
      onTap: tapSelectsPayment ? widget.onApprove : () => setState(() => _expanded = !_expanded),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 8.h),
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
                          '${r.coverTrainerName != null ? ' · Cover: ${r.coverTrainerName}' : ''}'
                          '${r.joinsGroup ? ' · joins group' : ''}',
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
                HudBadge(text: r.statusBadgeLabel, color: _statusColor),
              ],
            ),
          ),

          // For Member Transfer requests, reasons MUST appear first and prominently.
          if (isTransferReasonsFirst)
            Container(
              margin: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TRANSFER REASONS',
                    style: AppTypography.hudLabel.copyWith(color: AppColors.warning),
                  ),
                  SizedBox(height: 4.h),
                  Text(r.reason!, style: AppTypography.bodyMedium),
                ],
              ),
            ),

          // InstaPay receipt screenshot preview.
          if ((r.type == RequestType.subscriptionRenewal || r.type == RequestType.coachJoin) &&
              r.receiptUrl != null &&
              r.receiptUrl!.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              child: GestureDetector(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => Dialog(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12.r),
                      child: Image.network(r.receiptUrl!, fit: BoxFit.contain),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('INSTAPAY SCREENSHOT (TAP TO ZOOM)', style: AppTypography.hudLabel),
                    SizedBox(height: 6.h),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: Image.network(
                        r.receiptUrl!,
                        height: 130.h,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 10.h),
            child: _StageStepper(request: r, color: _statusColor),
          ),
          if (r.status.isPending)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              child: Row(
                children: [
                  const Icon(Icons.hourglass_top_rounded, size: 16, color: AppColors.warning),
                  SizedBox(width: 6.w),
                  Flexible(
                    child: Text(
                      tapSelectsPayment
                          ? 'Accepted by coach! Tap here to select payment method'
                          : widget.canAct
                          ? 'Waiting on you'
                          : 'Waiting on: ${r.holderLabel}',
                      style: AppTypography.label.copyWith(
                        color: tapSelectsPayment ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (closedWithReason)
            Container(
              margin: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: _statusColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: _statusColor),
                  SizedBox(width: 8.w),
                  Expanded(child: Text(r.cancelReason!, style: AppTypography.bodyMedium)),
                ],
              ),
            ),
          if (!isTransferReasonsFirst && r.reason != null && r.reason!.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
              child: Text('“${r.reason}”', style: AppTypography.bodyMedium),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 8.h),
            child: Row(
              children: [
                Text(
                  _expanded ? 'HIDE HISTORY' : 'HISTORY (${r.history.length})',
                  style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                ),
                Icon(
                  _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ],
            ),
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
          if (widget.canConvertToCash) ...[
            const Divider(),
            TextButton.icon(
              onPressed: widget.busy ? null : widget.onConvertToCash,
              style: TextButton.styleFrom(foregroundColor: AppColors.warning),
              icon: const Icon(Icons.currency_exchange_rounded, size: 18),
              label: const Text('REJECT INSTAPAY & CONVERT TO CASH (DIRECTOR)'),
            ),
          ],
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
                        child: Text(widget.rejectLabel),
                      ),
                    ),
                    Container(width: 1, height: 36.h, color: AppColors.border),
                    Expanded(
                      child: TextButton(
                        onPressed: widget.onApprove,
                        child: Text(widget.approveLabel),
                      ),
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

class _StageStepper extends StatelessWidget {
  const _StageStepper({required this.request, required this.color});

  final AppRequest request;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final stages = RequestPolicy.stages(request);
    final approved = request.status == RequestStatus.approved;
    final closed = !request.status.isPending && !approved;
    final current = RequestPolicy.stageIndex(request);
    final reached = closed
        ? (request.history.length - 1).clamp(0, stages.length - 2)
        : current.clamp(0, stages.length - 1);

    return Row(
      children: [
        for (var i = 0; i < stages.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0
                            ? Colors.transparent
                            : (i <= reached ? color : AppColors.borderBright),
                      ),
                    ),
                    _Dot(
                      done: approved || i < reached,
                      active: request.status.isPending && i == reached,
                      failed: closed && i == reached,
                      color: color,
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == stages.length - 1
                            ? Colors.transparent
                            : (i < reached ? color : AppColors.borderBright),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  stages[i].toUpperCase(),
                  style: AppTypography.hudLabel.copyWith(
                    fontSize: 8.5,
                    color: i <= reached ? AppColors.textPrimary : AppColors.textHint,
                  ),
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done, required this.active, required this.failed, required this.color});

  final bool done;
  final bool active;
  final bool failed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done || failed ? color : AppColors.surfaceHigh,
        border: Border.all(
          color: done || active || failed ? color : AppColors.borderBright,
          width: 2,
        ),
        boxShadow: active ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 8)] : null,
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 10, color: AppColors.onPrimary)
          : failed
          ? const Icon(Icons.close_rounded, size: 10, color: AppColors.onPrimary)
          : null,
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
