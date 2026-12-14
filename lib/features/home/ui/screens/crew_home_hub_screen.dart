import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/logic/trainer_schedule_cubit.dart';
import '../../../booking/logic/trainer_schedule_state.dart';
import '../../../breaks/ui/widgets/break_panel.dart';
import '../../../insights/logic/insights_cubit.dart';
import '../../../insights/logic/insights_state.dart';
import '../../../requests/logic/requests_cubit.dart';
import '../../../requests/logic/requests_state.dart';
import '../../../targets/data/models/branch_target.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../../team/ui/widgets/coach_join_qr_helper.dart';

/// Simplified 4-icon Home Hub for Crew roles (Trainer, Assistant, Manager, Director).
class CrewHomeHubScreen extends StatelessWidget {
  const CrewHomeHubScreen({
    super.key,
    required this.onToday,
    required this.onMembers,
    required this.onTarget,
    required this.onInsights,
    required this.onTeam,
    required this.onBreaks,
    required this.onRequests,
    required this.onReports,
  });

  final VoidCallback onToday;
  final VoidCallback onMembers;
  final VoidCallback onTarget;
  final VoidCallback onInsights;
  final VoidCallback onTeam;
  final VoidCallback onBreaks;
  final VoidCallback onRequests;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final user = getIt<SessionStore>().requireUser;
    final role = user.role;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
      children: [
        _Header(user: user, onReports: onReports).hudIn(0),
        SizedBox(height: 12.h),
        if (role.isTrainer) ...[
          _TrainerCommentsBanner(trainerId: user.uid),
          const BreakPanel().hudIn(1),
          SizedBox(height: 12.h),
        ],
        _SummaryPair(user: user, onRequests: onRequests, onToday: onToday, onInsights: onInsights)
            .hudIn(1),
        SizedBox(height: 16.h),
        BlocBuilder<RequestsCubit, RequestsState>(
          builder: (context, _) {
            final reqBadge = context.read<RequestsCubit>().actionable.length;
            final tiles = _tilesForRole(role, reqBadge);
            return GridView.count(
              crossAxisCount: wide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12.h,
              crossAxisSpacing: 12.w,
              childAspectRatio: wide ? 1.25 : 1.15,
              children: [
                for (final t in tiles)
                  _HubTile(
                    icon: t.icon,
                    title: t.title,
                    subtitle: t.subtitle,
                    color: t.color,
                    badge: t.badge,
                    onTap: t.onTap,
                  ),
              ],
            );
          },
        ).hudIn(2),
        if (role.isDirector) ...[
          SizedBox(height: 14.h),
          BlocBuilder<RequestsCubit, RequestsState>(
            builder: (context, _) {
              final reqBadge = context.read<RequestsCubit>().actionable.length;
              return HudCard(
                highlighted: reqBadge > 0,
                onTap: onRequests,
                padding: EdgeInsets.all(14.r),
                child: Row(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      color: reqBadge > 0 ? AppColors.warning : AppColors.primary,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Pending Requests & Approvals', style: AppTypography.title),
                          Text(
                            reqBadge > 0
                                ? '$reqBadge request${reqBadge == 1 ? '' : 's'} waiting on you'
                                : 'All caught up — view ongoing & history',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    if (reqBadge > 0) HudBadge(text: '$reqBadge', color: AppColors.danger),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              );
            },
          ).hudIn(3),
        ],
        if (role.isTrainer) _UpNextToday(onToday: onToday).hudIn(3),
      ],
    );
  }

  List<_TileSpec> _tilesForRole(UserRole role, int reqBadge) {
    if (role.isTrainer) {
      return [
        _TileSpec(
          icon: Icons.today_rounded,
          title: 'Today',
          subtitle: 'Schedule & check-ins',
          color: AppColors.primary,
          onTap: onToday,
        ),
        _TileSpec(
          icon: Icons.groups_rounded,
          title: 'My Members',
          subtitle: 'Plans & InBody logs',
          color: AppColors.success,
          onTap: onMembers,
        ),
        _TileSpec(
          icon: Icons.track_changes_rounded,
          title: 'My Target',
          subtitle: 'Monthly goal & revenue',
          color: AppColors.violet,
          onTap: onTarget,
        ),
        _TileSpec(
          icon: Icons.inbox_rounded,
          title: 'Requests',
          subtitle: reqBadge > 0 ? '$reqBadge waiting on you' : 'Joins & renewals',
          color: reqBadge > 0 ? AppColors.warning : AppColors.info,
          badge: reqBadge,
          onTap: onRequests,
        ),
      ];
    }
    if (role.isAssistant) {
      return [
        _TileSpec(
          icon: Icons.insights_rounded,
          title: 'Insights',
          subtitle: 'Branch KPIs & charts',
          color: AppColors.primary,
          onTap: onInsights,
        ),
        _TileSpec(
          icon: Icons.track_changes_rounded,
          title: 'Target Board',
          subtitle: 'Trainer targets',
          color: AppColors.violet,
          onTap: onTarget,
        ),
        _TileSpec(
          icon: Icons.front_hand_rounded,
          title: 'Breaks Board',
          subtitle: 'Live coach breaks',
          color: AppColors.success,
          onTap: onBreaks,
        ),
        _TileSpec(
          icon: Icons.inbox_rounded,
          title: 'Requests',
          subtitle: reqBadge > 0 ? '$reqBadge waiting on you' : 'Approvals inbox',
          color: reqBadge > 0 ? AppColors.warning : AppColors.info,
          badge: reqBadge,
          onTap: onRequests,
        ),
      ];
    }
    if (role.isManager) {
      return [
        _TileSpec(
          icon: Icons.insights_rounded,
          title: 'Insights',
          subtitle: 'Branch KPIs & charts',
          color: AppColors.primary,
          onTap: onInsights,
        ),
        _TileSpec(
          icon: Icons.track_changes_rounded,
          title: 'Target Board',
          subtitle: 'Allocate & track',
          color: AppColors.violet,
          onTap: onTarget,
        ),
        _TileSpec(
          icon: Icons.badge_rounded,
          title: 'My Team',
          subtitle: 'Crew & Coach QR',
          color: AppColors.success,
          onTap: onTeam,
        ),
        _TileSpec(
          icon: Icons.inbox_rounded,
          title: 'Requests',
          subtitle: reqBadge > 0 ? '$reqBadge waiting on you' : 'Approvals & onboarding',
          color: reqBadge > 0 ? AppColors.warning : AppColors.info,
          badge: reqBadge,
          onTap: onRequests,
        ),
      ];
    }
    // PT Director
    return [
      _TileSpec(
        icon: Icons.insights_rounded,
        title: 'Insights',
        subtitle: 'All branches KPIs',
        color: AppColors.primary,
        onTap: onInsights,
      ),
      _TileSpec(
        icon: Icons.track_changes_rounded,
        title: 'Target Board',
        subtitle: 'Branch & coach targets',
        color: AppColors.violet,
        onTap: onTarget,
      ),
      _TileSpec(
        icon: Icons.badge_rounded,
        title: 'Team & QR',
        subtitle: 'Crew & branches',
        color: AppColors.success,
        onTap: onTeam,
      ),
      _TileSpec(
        icon: Icons.picture_as_pdf_rounded,
        title: 'PDF Reports',
        subtitle: 'Sales, attendance & sessions',
        color: AppColors.gold,
        onTap: onReports,
      ),
    ];
  }
}

class _TileSpec {
  const _TileSpec({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final int badge;
}

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.onReports});

  final AppUser user;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final role = user.role;
    final coachQr = QrPayload.coachJoin(
      trainerId: user.uid,
      branchId: user.branchId ?? '',
      trainerName: user.name,
    );
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('HI, ${user.firstName.toUpperCase()}', style: AppTypography.hudHeadline),
              Row(
                children: [
                  HudBadge(text: role.label, color: AppColors.primary),
                  SizedBox(width: 8.w),
                  Text(DateX.pretty(DateTime.now()), style: AppTypography.caption),
                ],
              ),
            ],
          ),
        ),
        if (role.isTrainer) ...[
          IconButton(
            tooltip: 'My Coach QR',
            onPressed: () => showQrDialog(
              context,
              title: 'My Coach QR',
              subtitle: 'New members scan this code to join you.',
              copyValue: coachQr,
              qrWidget: QrImageView(data: coachQr, size: 200),
            ),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
          ),
          IconButton(
            tooltip: 'Scan Member QR',
            onPressed: () async {
              final raw = await scanQrCode(
                context,
                title: 'Scan Member QR',
                hint: 'Scan a member\'s QR to open profile or check in.',
              );
              if (raw == null || !context.mounted) return;
              final cid = QrPayload.parseMemberPass(raw);
              if (cid == null) {
                showHudSnack(context, 'Invalid member QR code.', error: true);
                return;
              }
              context.push(AppRoutes.clientDetails(cid));
            },
            icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
          ),
        ],
        if (role.isManager || role.isDirector)
          IconButton(
            tooltip: 'Coach Join QR',
            onPressed: () => showCoachJoinQrDialog(context, viewer: user),
            icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
          ),
        if (role.isDirector || role.isManager)
          IconButton(
            tooltip: 'PDF Reports',
            onPressed: onReports,
            icon: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.gold),
          ),
      ],
    );
  }
}

class _SummaryPair extends StatelessWidget {
  const _SummaryPair({
    required this.user,
    required this.onRequests,
    required this.onToday,
    required this.onInsights,
  });

  final AppUser user;
  final VoidCallback onRequests;
  final VoidCallback onToday;
  final VoidCallback onInsights;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RequestsCubit, RequestsState>(
      builder: (context, _) {
        final reqCount = context.read<RequestsCubit>().actionable.length;
        if (user.role.isTrainer) {
          return BlocBuilder<TrainerScheduleCubit, TrainerScheduleState>(
            builder: (context, sState) {
              final daySessions = sState.daySessions;
              final membersCount = daySessions.fold<int>(0, (a, s) => a + s.clientIds.length);
              return Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      icon: Icons.event_note_rounded,
                      label: 'TODAY SESSIONS',
                      value: '${daySessions.length}',
                      sub: '$membersCount member${membersCount == 1 ? '' : 's'} booked',
                      color: AppColors.primary,
                      onTap: onToday,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _SummaryCard(
                      icon: Icons.inbox_rounded,
                      label: 'NEEDS ME',
                      value: '$reqCount',
                      sub: reqCount == 0 ? 'All clear' : 'Pending action',
                      color: reqCount > 0 ? AppColors.warning : AppColors.success,
                      onTap: onRequests,
                    ),
                  ),
                ],
              );
            },
          );
        }

        return BlocBuilder<InsightsCubit, InsightsState>(
          builder: (context, iState) {
            final data = iState.data;
            return Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    icon: Icons.groups_rounded,
                    label: user.role.isDirector ? 'ALL BRANCHES' : 'MY BRANCH',
                    value: data == null ? '—' : '${data.members}',
                    sub: data == null ? 'Loading...' : '${data.trainers} coaches active',
                    color: AppColors.primary,
                    onTap: onInsights,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _SummaryCard(
                    icon: Icons.inbox_rounded,
                    label: 'NEEDS ME',
                    value: '$reqCount',
                    sub: reqCount == 0 ? 'All clear' : 'Pending approval',
                    color: reqCount > 0 ? AppColors.warning : AppColors.success,
                    onTap: onRequests,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      onTap: onTap,
      padding: EdgeInsets.all(14.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17.r, color: color),
              SizedBox(width: 6.w),
              Text(label, style: AppTypography.hudLabel),
            ],
          ),
          SizedBox(height: 8.h),
          Text(value, style: AppTypography.number.copyWith(fontSize: 24, color: color)),
          SizedBox(height: 2.h),
          Text(sub, style: AppTypography.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      onTap: onTap,
      highlighted: badge > 0,
      padding: EdgeInsets.all(14.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, color: color, size: 24.r),
              ),
              if (badge > 0) HudBadge(text: '$badge', color: AppColors.danger),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTypography.title.copyWith(fontSize: 15)),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: AppTypography.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrainerCommentsBanner extends StatelessWidget {
  const _TrainerCommentsBanner({required this.trainerId});

  final String trainerId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TrainerComment>>(
      stream: getIt<TargetsRepository>().watchTrainerComments(trainerId),
      builder: (context, snap) {
        final comments = snap.data ?? const [];
        if (comments.isEmpty) return const SizedBox.shrink();
        final unread = comments.where((c) => !c.read).length;
        final latest = comments.first;
        return Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: HudCard(
            highlighted: unread > 0,
            onTap: () => getIt<TargetsRepository>().markCommentsRead(trainerId),
            padding: EdgeInsets.all(10.r),
            child: Row(
              children: [
                Icon(
                  Icons.comment_rounded,
                  color: unread > 0 ? AppColors.primary : AppColors.textSecondary,
                  size: 18,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    '${latest.authorName}: ${latest.text}',
                    style: AppTypography.caption.copyWith(color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (unread > 0) HudBadge(text: '$unread NEW', color: AppColors.primary),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UpNextToday extends StatelessWidget {
  const _UpNextToday({required this.onToday});

  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrainerScheduleCubit, TrainerScheduleState>(
      builder: (context, state) {
        final list = state.daySessions;
        if (list.isEmpty) return const SizedBox.shrink();
        final s = list.first;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'First Session'),
            HudCard(
              highlighted: true,
              onTap: onToday,
              padding: EdgeInsets.all(12.r),
              child: Row(
                children: [
                  const Icon(Icons.schedule_rounded, color: AppColors.primary),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      '${DateX.hourRange(s.hour)} · ${s.clientIds.length} member(s)',
                      style: AppTypography.title.copyWith(fontSize: 14),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
