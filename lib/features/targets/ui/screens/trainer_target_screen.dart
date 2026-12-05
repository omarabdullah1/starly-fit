import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/branch_target.dart';
import '../../data/repositories/targets_repository.dart';

/// Detailed monthly target, achieved revenue, subscription breakdown & manager
/// comments for a single trainer (accessible as a Trainer tab and by Managers/Directors).
class TrainerTargetScreen extends StatefulWidget {
  const TrainerTargetScreen({super.key, required this.trainerId, this.embedded = false});

  final String trainerId;
  final bool embedded;

  @override
  State<TrainerTargetScreen> createState() => _TrainerTargetScreenState();
}

class _TrainerTargetScreenState extends State<TrainerTargetScreen> {
  final _targetsRepo = getIt<TargetsRepository>();
  final _teamRepo = getIt<TeamRepository>();
  final _clientsRepo = getIt<ClientsRepository>();
  final _bookingRepo = getIt<BookingRepository>();
  late final AppUser _viewer = getIt<SessionStore>().requireUser;

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _shiftMonth(int delta) => setState(() {
    _month = DateTime(_month.year, _month.month + delta);
  });

  String get _monthLabel {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${names[_month.month - 1]} ${_month.year}';
  }

  String get _fromDayKey => DateX.dayKey(DateTime(_month.year, _month.month, 1));
  String get _toDayKey => DateX.dayKey(DateTime(_month.year, _month.month + 1, 0));

  Future<void> _request15Unlock(AppUser trainer) async {
    final ok = await confirmHud(
      context,
      title: 'Request 15% Discount',
      message: 'Send an unlock request to the Fitness Director?',
      confirm: 'Send',
    );
    if (!ok || !mounted) return;
    final res = await getIt<RequestsRepository>().createDiscountUnlockRequest(trainer: trainer);
    if (!mounted) return;
    res.when(
      success: (_) => showHudSnack(context, '15% unlock request sent to Director'),
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  Future<void> _openAddCommentSheet(AppUser trainer) async {
    final ctrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          28.h + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('COMMENT TO ${trainer.firstName.toUpperCase()}', style: AppTypography.hudHeadline),
            SizedBox(height: 10.h),
            TextField(
              controller: ctrl,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Write feedback or coaching guidance...'),
            ),
            SizedBox(height: 14.h),
            NeonButton(
              label: 'Send Comment',
              icon: Icons.send_rounded,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    final text = ctrl.text.trim();
    ctrl.dispose();
    if (sent != true || text.isEmpty || !mounted) return;
    final res = await _targetsRepo.addTrainerComment(trainer: trainer, author: _viewer, text: text);
    if (!mounted) return;
    res.when(
      success: (_) => showHudSnack(context, 'Comment sent to ${trainer.firstName}'),
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _teamRepo.watchUser(widget.trainerId),
      builder: (context, trainerSnap) {
        final trainer =
            trainerSnap.data ?? (_viewer.uid == widget.trainerId ? _viewer : null);
        if (trainer == null) {
          final loader = trainerSnap.connectionState == ConnectionState.waiting
              ? const LoadingView()
              : const EmptyState(icon: Icons.person_off_rounded, title: 'Coach not found');
          return widget.embedded ? loader : HudScaffold(title: 'Coach Target', body: loader);
        }

        final branchId = trainer.branchId ?? '';
        final isSelf = _viewer.uid == trainer.uid;
        final canSeeComments = isSelf || _viewer.role.isManager || _viewer.role.isDirector;

        final content = ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, widget.embedded ? 120.h : 40.h),
          children: [
            if (widget.embedded)
              Row(
                children: [
                  Expanded(child: Text('MY TARGET', style: AppTypography.hudHeadline)),
                  HudBadge(
                    text: trainer.discount15Unlocked ? '15% UNLOCKED' : 'MAX 10%',
                    color: trainer.discount15Unlocked ? AppColors.success : AppColors.warning,
                  ),
                ],
              ),
            SizedBox(height: 6.h),
            // Month picker
            Row(
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primary),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _monthLabel.toUpperCase(),
                      style: AppTypography.hudTitle.copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            StreamBuilder<BranchTarget?>(
              stream: branchId.isEmpty
                  ? Stream.value(null)
                  : _targetsRepo.watchBranchTarget(branchId, _month.year, _month.month),
              builder: (context, targetSnap) {
                final target = targetSnap.data;
                return StreamBuilder<List<Client>>(
                  stream: _clientsRepo.watchTrainerClients(trainer.uid),
                  builder: (context, clientsSnap) {
                    final clients = clientsSnap.data ?? const [];
                    return StreamBuilder<List<TrainingSession>>(
                      stream: _bookingRepo.watchTrainerRange(
                        trainer.uid,
                        _fromDayKey,
                        _toDayKey,
                      ),
                      builder: (context, sessSnap) {
                        final monthSessions = sessSnap.data ?? const [];
                        return _DetailsBody(
                          viewer: _viewer,
                          trainer: trainer,
                          month: _month,
                          target: target,
                          clients: clients,
                          monthSessions: monthSessions,
                          onRequest15Unlock: () => _request15Unlock(trainer),
                          canSeeComments: canSeeComments,
                          commentsStream: canSeeComments
                              ? _targetsRepo.watchTrainerComments(trainer.uid)
                              : null,
                          onMarkRead: () => _targetsRepo.markCommentsRead(trainer.uid),
                          onAddComment: (_viewer.role.isManager || _viewer.role.isDirector)
                              ? () => _openAddCommentSheet(trainer)
                              : null,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        );

        if (widget.embedded) return content;
        return HudScaffold(title: '${trainer.firstName} · Target', body: content);
      },
    );
  }
}

class _DetailsBody extends StatelessWidget {
  const _DetailsBody({
    required this.viewer,
    required this.trainer,
    required this.month,
    required this.target,
    required this.clients,
    required this.monthSessions,
    required this.onRequest15Unlock,
    required this.canSeeComments,
    required this.commentsStream,
    required this.onMarkRead,
    this.onAddComment,
  });

  final AppUser viewer;
  final AppUser trainer;
  final DateTime month;
  final BranchTarget? target;
  final List<Client> clients;
  final List<TrainingSession> monthSessions;
  final VoidCallback onRequest15Unlock;
  final bool canSeeComments;
  final Stream<List<TrainerComment>>? commentsStream;
  final VoidCallback onMarkRead;
  final VoidCallback? onAddComment;

  @override
  Widget build(BuildContext context) {
    final assigned = target?.targetFor(trainer.uid) ?? 0;
    final achieved = target?.achievedFor(trainer.uid) ?? 0;
    final remaining = target?.remainingFor(trainer.uid) ?? 0;
    final branchGoal = target?.totalTarget ?? 0;
    final branchShare = branchGoal > 0 ? ((assigned / branchGoal) * 100) : 0.0;
    final pct = assigned > 0 ? (achieved / assigned).clamp(0.0, 1.0) : 0.0;
    final rawPct = assigned > 0 ? (achieved / assigned * 100) : 0.0;
    final goalHit = assigned > 0 && achieved >= assigned;

    final plans = [
      for (final c in clients)
        (client: c, plan: c.planFor(trainer.uid)),
    ];
    final activeCount = plans
        .where((e) => (e.plan?.subscriptionStatus ?? e.client.subscriptionStatus).isActive)
        .length;
    final pendingCount = plans
        .where((e) => (e.plan?.subscriptionStatus ?? e.client.subscriptionStatus).isPending)
        .length;
    final totalRemainingSessions = plans.fold<int>(
      0,
      (sum, e) => sum + (e.plan?.remainingSessions ?? e.client.remainingSessions),
    );
    final completedThisMonth = monthSessions
        .where((s) => s.status == SessionStatus.completed)
        .length;
    final upcomingThisMonth = monthSessions
        .where((s) => s.status == SessionStatus.booked || s.status == SessionStatus.pending)
        .length;

    // Payment method totals for plans activated in the selected month
    double cashTotal = 0;
    int cashCount = 0;
    double instaTotal = 0;
    int instaCount = 0;
    for (final e in plans) {
      final act = e.plan?.activatedAt ?? e.client.activatedAt;
      if (act == null || act.year != month.year || act.month != month.month) continue;
      final paid = e.plan?.paidAmount ?? e.client.paidAmount;
      if (paid <= 0) continue;
      final pm = (e.plan?.paymentMethod ?? e.client.paymentMethod ?? 'cash').toLowerCase();
      if (pm == 'instapay') {
        instaTotal += paid;
        instaCount++;
      } else {
        cashTotal += paid;
        cashCount++;
      }
    }

    final sortedPlans = [...plans]
      ..sort((a, b) {
        final aDate = a.plan?.activatedAt ?? a.client.activatedAt ?? DateTime(2000);
        final bDate = b.plan?.activatedAt ?? b.client.activatedAt ?? DateTime(2000);
        return bDate.compareTo(aDate);
      });
    final relevantEvents = target?.eventsFor(trainer.uid) ?? const <TargetEvent>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Hero target card
        HudCard(
          highlighted: true,
          accent: goalHit ? AppColors.success : AppColors.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InitialsAvatar(
                    initials: trainer.initials,
                    gender: trainer.gender,
                    online: trainer.active,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(trainer.name, style: AppTypography.title),
                        Text(
                          '${trainer.role.isAssistant ? 'Assistant' : trainer.schedule.shiftType.label} · '
                          '${DateX.hourLabel(trainer.schedule.startHour)}–${DateX.hourLabel(trainer.schedule.endHour)}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${rawPct.toStringAsFixed(0)}%',
                        style: AppTypography.number.copyWith(
                          fontSize: 24,
                          color: goalHit ? AppColors.success : AppColors.primary,
                        ),
                      ),
                      if (goalHit)
                        const HudBadge(text: 'Goal Reached', color: AppColors.success),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 10.h,
                  backgroundColor: AppColors.surfaceHigh,
                  color: goalHit ? AppColors.success : AppColors.primary,
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  _StatCol('TARGET', '${assigned.toStringAsFixed(0)} EGP', AppColors.textPrimary),
                  _StatCol('ACHIEVED', '${achieved.toStringAsFixed(0)} EGP', AppColors.success),
                  _StatCol('REMAINING', '${remaining.toStringAsFixed(0)} EGP', AppColors.warning),
                  _StatCol(
                    'BRANCH %',
                    branchGoal > 0 ? '${branchShare.toStringAsFixed(0)}%' : '-',
                    AppColors.info,
                  ),
                ],
              ),
              if (viewer.uid == trainer.uid && !trainer.discount15Unlocked) ...[
                SizedBox(height: 12.h),
                NeonButton(
                  label: 'Request 15% Discount Unlock',
                  icon: Icons.lock_open_rounded,
                  variant: NeonVariant.ghost,
                  height: 38.h,
                  onPressed: onRequest15Unlock,
                ),
              ],
            ],
          ),
        ),

        // 2. Activity & payment breakdown
        const SectionHeader(title: 'Monthly Breakdown'),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                icon: Icons.groups_rounded,
                label: 'Active Members',
                value: '$activeCount / ${plans.length}',
                sub: pendingCount > 0 ? '$pendingCount pending' : 'All settled',
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _MetricTile(
                icon: Icons.fitness_center_rounded,
                label: 'Sessions Left',
                value: '$totalRemainingSessions',
                sub: '$completedThisMonth done · $upcomingThisMonth booked',
                color: AppColors.info,
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                icon: Icons.payments_rounded,
                label: 'Cash (Month)',
                value: '${cashTotal.toStringAsFixed(0)} EGP',
                sub: '$cashCount payment${cashCount == 1 ? '' : 's'}',
                color: AppColors.success,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: _MetricTile(
                icon: Icons.account_balance_wallet_rounded,
                label: 'InstaPay (Month)',
                value: '${instaTotal.toStringAsFixed(0)} EGP',
                sub: '$instaCount payment${instaCount == 1 ? '' : 's'}',
                color: AppColors.violet,
              ),
            ),
          ],
        ),

        // 3. Manager & Director direct comments
        if (canSeeComments && commentsStream != null)
          StreamBuilder<List<TrainerComment>>(
            stream: commentsStream,
            builder: (context, cSnap) {
              final comments = cSnap.data ?? const [];
              final unread = comments.where((c) => !c.read).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: 'Manager Comments',
                    trailing: unread > 0 ? '$unread unread' : '${comments.length}',
                  ),
                  if (viewer.uid == trainer.uid && unread > 0)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: NeonButton(
                        label: 'Mark Comments Read',
                        icon: Icons.done_all_rounded,
                        variant: NeonVariant.ghost,
                        height: 36.h,
                        onPressed: onMarkRead,
                      ),
                    ),
                  if (onAddComment != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: NeonButton(
                        label: 'Send Coaching Comment',
                        icon: Icons.add_comment_rounded,
                        variant: NeonVariant.ghost,
                        height: 36.h,
                        onPressed: onAddComment,
                      ),
                    ),
                  if (comments.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(bottom: 6.h),
                      child: Text(
                        'No feedback comments from management yet.',
                        style: AppTypography.caption,
                      ),
                    )
                  else
                    for (final c in comments)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: HudCard(
                          highlighted: !c.read,
                          accent: !c.read ? AppColors.primary : null,
                          padding: EdgeInsets.all(12.r),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${c.authorName} · ${c.authorRole}',
                                      style: AppTypography.hudLabel.copyWith(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${DateX.short(c.createdAt)} ${DateX.time(c.createdAt)}',
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                              SizedBox(height: 6.h),
                              Text(c.text, style: AppTypography.bodyMedium),
                            ],
                          ),
                        ),
                      ),
                ],
              );
            },
          ),

        // 4. Monthly Activity Log (what happened this month)
        SectionHeader(
          title: 'Monthly Activity Log',
          trailing: '${relevantEvents.length}',
        ),
        if (relevantEvents.isEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Text(
              'No activity recorded for this month yet.',
              style: AppTypography.caption,
            ),
          )
        else
          for (final ev in relevantEvents)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: HudCard(
                padding: EdgeInsets.all(11.r),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      ev.action == 'revenue'
                          ? Icons.payments_rounded
                          : ev.action == 'branch_target'
                          ? Icons.flag_rounded
                          : Icons.pie_chart_rounded,
                      size: 18.r,
                      color: ev.action == 'revenue' ? AppColors.success : AppColors.primary,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ev.summary, style: AppTypography.bodyMedium.copyWith(fontSize: 13)),
                          SizedBox(height: 2.h),
                          Text(
                            '${ev.actorName} (${ev.actorRole}) · ${DateX.short(ev.at)} ${DateX.time(ev.at)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    if (ev.amount != null && ev.amount! > 0)
                      HudBadge(
                        text: '${ev.amount!.toStringAsFixed(0)} EGP',
                        color: ev.action == 'revenue' ? AppColors.success : AppColors.primary,
                      ),
                  ],
                ),
              ),
            ),

        // 5. Member-by-member revenue & package breakdown
        SectionHeader(title: 'Members & Plans', trailing: '${sortedPlans.length}'),
        if (sortedPlans.isEmpty)
          const EmptyState(
            icon: Icons.group_off_rounded,
            title: 'No members assigned yet',
            message: 'Share your Coach QR so members can join you.',
          )
        else
          for (final item in sortedPlans)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: _MemberTargetRow(client: item.client, plan: item.plan, trainerId: trainer.uid),
            ),
      ],
    );
  }
}

class _StatCol extends StatelessWidget {
  const _StatCol(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption.copyWith(fontSize: 10)),
          SizedBox(height: 2.h),
          Text(
            value,
            style: AppTypography.label.copyWith(fontSize: 12, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      padding: EdgeInsets.all(12.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16.r, color: color),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: AppTypography.hudLabel.copyWith(fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(value, style: AppTypography.number.copyWith(fontSize: 18, color: color)),
          SizedBox(height: 2.h),
          Text(sub, style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _MemberTargetRow extends StatelessWidget {
  const _MemberTargetRow({
    required this.client,
    required this.plan,
    required this.trainerId,
  });

  final Client client;
  final CoachSubscription? plan;
  final String trainerId;

  @override
  Widget build(BuildContext context) {
    final status = plan?.subscriptionStatus ?? client.subscriptionStatus;
    final type = plan?.trainingType ?? client.trainingType;
    final pkg = plan?.packageSessions ?? client.packageSessions;
    final rem = plan?.remainingSessions ?? client.remainingSessions;
    final used = (pkg - rem).clamp(0, pkg);
    final basePrice = plan?.packagePrice ?? client.packagePrice;
    final discount = plan?.discountPct ?? client.discountPct;
    final paid = plan?.paidAmount ?? client.paidAmount;
    final paymentMethod = plan?.paymentMethod ?? client.paymentMethod;
    final activatedAt = plan?.activatedAt ?? client.activatedAt;
    final otherCoaches = client.allTrainerIds.where((id) => id != trainerId).length;

    final statusColor = status.isPending
        ? AppColors.warning
        : status.isActive
        ? AppColors.success
        : AppColors.danger;

    return HudCard(
      onTap: () => context.push(AppRoutes.clientDetails(client.id)),
      padding: EdgeInsets.all(12.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(initials: client.initials, gender: client.gender),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            client.name,
                            style: AppTypography.title.copyWith(fontSize: 15),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (client.hasTransferRequest) ...[
                          SizedBox(width: 6.w),
                          const HudBadge(text: 'Transfer', color: AppColors.warning),
                        ],
                      ],
                    ),
                    Text(
                      '${client.phone} · ${type.label}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              HudBadge(text: status.label, color: statusColor),
            ],
          ),
          SizedBox(height: 10.h),
          const Divider(height: 1, color: AppColors.border),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  pkg > 0
                      ? 'Sessions: $rem left / $pkg ($used used)'
                      : 'No active package yet',
                  style: AppTypography.bodyMedium.copyWith(fontSize: 12),
                ),
              ),
              if (paid > 0)
                Text(
                  '${paid.toStringAsFixed(0)} EGP',
                  style: AppTypography.label.copyWith(color: AppColors.primary, fontSize: 13),
                ),
            ],
          ),
          if (paid > 0 || activatedAt != null || otherCoaches > 0) ...[
            SizedBox(height: 4.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 4.h,
              children: [
                if (paymentMethod != null)
                  Text(
                    'Method: ${paymentMethod.toUpperCase()}',
                    style: AppTypography.caption,
                  ),
                if (discount > 0)
                  Text(
                    'Discount: -$discount% (of ${basePrice.toStringAsFixed(0)})',
                    style: AppTypography.caption.copyWith(color: AppColors.warning),
                  ),
                if (activatedAt != null)
                  Text(
                    'Activated: ${DateX.short(activatedAt)}',
                    style: AppTypography.caption,
                  ),
                if (otherCoaches > 0)
                  Text(
                    '+$otherCoaches other coach${otherCoaches == 1 ? '' : 'es'}',
                    style: AppTypography.caption.copyWith(color: AppColors.info),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
