import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../clients/data/models/client.dart';
import '../../data/models/session_stats.dart';
import '../../logic/session_history_state.dart';

/// Period chips + counters + per-person breakdown + session list.
/// Non-scrolling: embed it in a ListView.
class HistoryBody extends StatelessWidget {
  const HistoryBody({
    super.key,
    required this.scope,
    required this.sessions,
    required this.period,
    required this.onPeriod,
    this.clientId,
    this.ownTrainerId,
    this.trainerNames = const {},
    this.onPersonTap,
    this.showSessions = true,
  });

  final HistoryScope scope;
  final List<TrainingSession> sessions;
  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onPeriod;

  /// Member scope: whose sessions.
  final String? clientId;

  /// Member scope: assigned coach (other trainers are covers).
  final String? ownTrainerId;

  /// Branch scope: trainers to list even with no sessions.
  final Map<String, String> trainerNames;
  final ValueChanged<PersonStat>? onPersonTap;
  final bool showSessions;

  @override
  Widget build(BuildContext context) {
    final inPeriod = sessions.where((s) => period.contains(s.dayKey)).toList();
    final stats = switch (scope) {
      HistoryScope.trainer => SessionStats.forTrainer(inPeriod),
      HistoryScope.member => SessionStats.forMember(
        inPeriod,
        clientId: clientId!,
        ownTrainerId: ownTrainerId,
      ),
      HistoryScope.branch => SessionStats.forBranch(inPeriod, trainerNames: trainerNames),
    };
    final list =
        (scope == HistoryScope.member
                ? inPeriod.where((s) => s.isActive && s.clientIds.contains(clientId))
                : inPeriod.where((s) => s.isActive))
            .toList()
          ..sort((a, b) => b.startAt.compareTo(a.startAt));

    final peopleLabel = switch (scope) {
      HistoryScope.member => 'Coaches',
      _ => 'Members',
    };
    final breakdownTitle = switch (scope) {
      HistoryScope.trainer => 'Per member',
      HistoryScope.member => 'Per coach',
      HistoryScope.branch => 'Per trainer',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HudChipBar(
          padding: EdgeInsets.zero,
          options: [for (final p in StatsPeriod.values) p.label],
          selected: period.index,
          onChanged: (i) => onPeriod(StatsPeriod.values[i]),
        ),
        SizedBox(height: 12.h),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8.h,
          crossAxisSpacing: 8.w,
          childAspectRatio: 2.0,
          children: [
            StatTile(label: 'Sessions', value: '${stats.total}', icon: Icons.event_note_rounded),
            StatTile(
              label: 'Completed',
              value: '${stats.completed}',
              icon: Icons.task_alt_rounded,
              color: AppColors.success,
            ),
            StatTile(
              label: 'Booked ahead',
              value: '${stats.upcoming}',
              unit: stats.pending > 0 ? '+${stats.pending} pending' : null,
              icon: Icons.upcoming_rounded,
              color: AppColors.violet,
            ),
            StatTile(
              label: scope == HistoryScope.member ? peopleLabel : '$peopleLabel · spots',
              value: '${stats.people}',
              unit: scope == HistoryScope.member ? null : '${stats.memberSpots}',
              icon: Icons.groups_rounded,
              color: AppColors.warning,
            ),
          ],
        ),
        if (stats.unmarked > 0) ...[
          SizedBox(height: 8.h),
          Text(
            '${stats.unmarked} past session(s) not marked completed yet.',
            style: AppTypography.caption.copyWith(color: AppColors.warning),
          ),
        ],
        SectionHeader(title: breakdownTitle, trailing: '${stats.breakdown.length}'),
        if (stats.breakdown.isEmpty)
          Text('No sessions in this period.', style: AppTypography.caption)
        else
          for (final p in stats.breakdown)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _PersonRow(
                stat: p,
                scope: scope,
                onTap: onPersonTap == null ? null : () => onPersonTap!(p),
              ),
            ),
        if (showSessions) ...[
          SectionHeader(title: 'Sessions', trailing: '${list.length}'),
          if (list.isEmpty)
            Text('Nothing here yet.', style: AppTypography.caption)
          else
            for (final s in list)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: _SessionRow(
                  session: s,
                  scope: scope,
                  clientId: clientId,
                  ownTrainerId: ownTrainerId,
                ),
              ),
        ],
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.stat, required this.scope, this.onTap});

  final PersonStat stat;
  final HistoryScope scope;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final initials = stat.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
        .join();
    final progress = stat.total == 0 ? 0.0 : stat.completed / stat.total;
    return HudCard(
      onTap: onTap,
      padding: EdgeInsets.all(12.r),
      child: Row(
        children: [
          InitialsAvatar(initials: initials, size: 38.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        stat.name,
                        style: AppTypography.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (stat.cover) ...[
                      SizedBox(width: 6.w),
                      const HudBadge(text: 'Cover', color: AppColors.warning),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  [
                    '${stat.total} sessions',
                    '${stat.completed} done',
                    if (stat.upcoming > 0) '${stat.upcoming} booked',
                    if (scope == HistoryScope.branch) '${stat.members} members',
                  ].join(' · '),
                  style: AppTypography.caption,
                ),
                SizedBox(height: 6.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: AppColors.borderBright,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.scope, this.clientId, this.ownTrainerId});

  final TrainingSession session;
  final HistoryScope scope;
  final String? clientId;
  final String? ownTrainerId;

  @override
  Widget build(BuildContext context) {
    final outcome = SessionOutcome.of(session, clientId: clientId);
    final color = switch (outcome) {
      SessionOutcome.completed => AppColors.success,
      SessionOutcome.upcoming => AppColors.primary,
      SessionOutcome.pending => AppColors.warning,
      SessionOutcome.unmarked => AppColors.textHint,
      SessionOutcome.missed => AppColors.danger,
    };
    final group = session.type == TrainingType.group;
    final who = switch (scope) {
      HistoryScope.member =>
        '${session.trainerName ?? 'Coach'}'
            '${session.trainerId != ownTrainerId ? ' (cover)' : ''}',
      HistoryScope.trainer => session.clientNames.values.join(', '),
      HistoryScope.branch =>
        '${session.trainerName ?? 'Coach'} · ${session.clientNames.values.join(', ')}',
    };
    return HudCard(
      accent: color,
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 12.w, 10.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateX.pretty(session.startAt)} · ${DateX.hourLabel(session.hour)}'
                      .toUpperCase(),
                  style: AppTypography.hudTitle.copyWith(fontSize: 12.5),
                ),
                SizedBox(height: 2.h),
                Text(
                  who.isEmpty ? '-' : who,
                  style: AppTypography.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              HudBadge(text: outcome.label, color: color),
              SizedBox(height: 4.h),
              HudBadge(
                text: group ? 'Group ${session.clientIds.length}/${session.capacity}' : '1:1',
                color: group ? AppColors.violet : AppColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
