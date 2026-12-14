import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../data/models/insights.dart';
import '../../logic/insights_cubit.dart';
import '../../logic/insights_state.dart';
import '../widgets/leaderboard_view.dart';

/// KPI dashboard for assistants, managers and directors.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InsightsCubit, InsightsState>(
      builder: (context, state) {
        final cubit = context.read<InsightsCubit>();
        final data = state.data;
        return RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: cubit.load,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
            children: [
              Row(
                children: [
                  Expanded(child: Text('INSIGHTS', style: AppTypography.hudHeadline)),
                  IconButton(
                    tooltip: 'Target Board',
                    onPressed: () => context.push(AppRoutes.targets),
                    icon: const Icon(Icons.track_changes_rounded, color: AppColors.primary),
                  ),
                  IconButton(
                    tooltip: 'Sessions by trainer',
                    onPressed: () => context.push(AppRoutes.branchHistory),
                    icon: const Icon(Icons.query_stats_rounded, color: AppColors.primary),
                  ),
                  IconButton(
                    tooltip: 'Leaderboards',
                    onPressed: () => context.push(AppRoutes.leaderboard),
                    icon: const Icon(Icons.emoji_events_rounded, color: AppColors.gold),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: cubit.load,
                    icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                  ),
                ],
              ),
              if (data != null)
                Text(
                  data.branchName.toUpperCase(),
                  style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                ),
              if (cubit.canSwitchBranch && (data?.branches.isNotEmpty ?? false)) ...[
                SizedBox(height: 10.h),
                _BranchSwitcher(state: state),
              ],
              SizedBox(height: 12.h),
              if (state.status.isLoading && data == null)
                Padding(
                  padding: EdgeInsets.only(top: 120.h),
                  child: const LoadingView(),
                )
              else if (state.status == ViewStatus.failure && data == null)
                ErrorView(message: state.error ?? 'Failed', onRetry: cubit.load)
              else if (data != null) ...[
                if (state.status == ViewStatus.loading) const LinearProgressIndicator(minHeight: 2),
                _KpiGrid(data: data),
                SizedBox(height: 14.h),
                _WeeklyChart(values: data.weeklySessions),
                if (data.branches.isNotEmpty) ...[
                  const SectionHeader(title: 'Branches'),
                  for (final b in data.branches)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: _BranchRow(b: b, onTap: () => cubit.selectBranch(b.branchId)),
                    ),
                ],
                SectionHeader(
                  title: 'Top trainers',
                  trailing: '${data.trainerBoard.length}',
                  onTap: () => context.push(AppRoutes.leaderboard),
                ),
                LeaderboardView(entries: data.trainerBoard, limit: 5),
                SectionHeader(
                  title: 'Top members',
                  trailing: '${data.memberBoard.length}',
                  onTap: () => context.push(AppRoutes.leaderboard),
                ),
                LeaderboardView(
                  entries: data.memberBoard,
                  limit: 5,
                  onTap: (e) => context.push(AppRoutes.clientDetails(e.id)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BranchSwitcher extends StatelessWidget {
  const _BranchSwitcher({required this.state});

  final InsightsState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InsightsCubit>();
    final branches = state.data!.branches;
    return HudChipBar(
      padding: EdgeInsets.zero,
      options: ['All', ...branches.map((b) => b.branchName)],
      selected: state.branchId == null
          ? 0
          : branches.indexWhere((b) => b.branchId == state.branchId) + 1,
      onChanged: (i) => cubit.selectBranch(i == 0 ? null : branches[i - 1].branchId),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.data});

  final BranchInsights data;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      StatTile(label: 'Members', value: '${data.members}', icon: Icons.groups_rounded),
      StatTile(
        label: '1:1 / Group',
        value: '${data.oneToOneMembers}/${data.groupMembers}',
        icon: Icons.call_split_rounded,
        color: AppColors.violet,
      ),
      StatTile(label: 'Trainers', value: '${data.trainers}', icon: Icons.sports_rounded),
      StatTile(
        label: 'Sessions this week',
        value: '${data.sessionsThisWeek}',
        icon: Icons.calendar_view_week_rounded,
      ),
      StatTile(
        label: 'Completed this month',
        value: '${data.completedThisMonth}',
        icon: Icons.task_alt_rounded,
        color: AppColors.success,
      ),
      StatTile(
        label: 'Pending requests',
        value: '${data.pendingRequests}',
        icon: Icons.inbox_rounded,
        color: data.pendingRequests > 0 ? AppColors.warning : AppColors.primary,
      ),
      StatTile(
        label: 'Breaks today',
        value: '${data.breaksToday}',
        unit: '${data.breakMinutesToday}m',
        icon: Icons.front_hand_rounded,
      ),
      StatTile(
        label: 'Avg fat change',
        value: data.avgFatDelta == null
            ? '-'
            : '${data.avgFatDelta! > 0 ? '+' : ''}${data.avgFatDelta}',
        unit: '%',
        icon: Icons.trending_down_rounded,
        color: (data.avgFatDelta ?? 0) <= 0 ? AppColors.success : AppColors.danger,
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return GridView.count(
      crossAxisCount: wide ? 4 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8.h,
      crossAxisSpacing: 8.w,
      childAspectRatio: wide ? 1.85 : 1.9,
      children: [for (var i = 0; i < tiles.length; i++) tiles[i].hudIn(i)],
    );
  }
}

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.values});

  final List<int> values;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final maxV = values.isEmpty ? 1 : values.reduce((a, b) => a > b ? a : b);
    final today = DateTime.now().weekday - 1;
    return HudCard(
      padding: EdgeInsets.fromLTRB(12.w, 14.h, 12.w, 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SESSIONS · THIS WEEK', style: AppTypography.hudLabel),
          SizedBox(height: 12.h),
          SizedBox(
            height: 140.h,
            child: BarChart(
              BarChartData(
                maxY: (maxV + 1).toDouble(),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surfaceHigh,
                    getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                      '${rod.toY.toInt()}',
                      AppTypography.label.copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (v, meta) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _labels[v.toInt()],
                          style: AppTypography.hudLabel.copyWith(
                            color: v.toInt() == today ? AppColors.primary : AppColors.textHint,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < 7; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: i < values.length ? values[i].toDouble() : 0,
                          width: 16.w,
                          borderRadius: BorderRadius.circular(4.r),
                          gradient: i == today
                              ? AppColors.primaryGradient
                              : const LinearGradient(
                                  colors: [AppColors.primaryMuted, AppColors.borderBright],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: (maxV + 1).toDouble(),
                            color: AppColors.surfaceHigh,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 500),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchRow extends StatelessWidget {
  const _BranchRow({required this.b, required this.onTap});

  final BranchInsights b;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HudCard(
      onTap: onTap,
      padding: EdgeInsets.all(12.r),
      child: Row(
        children: [
          const Icon(Icons.store_mall_directory_rounded, color: AppColors.primary),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  b.branchName.toUpperCase(),
                  style: AppTypography.hudTitle.copyWith(fontSize: 13.5),
                ),
                Text(
                  '${b.members} members · ${b.trainers} trainers · ${b.sessionsThisWeek} sessions/wk',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          if (b.pendingRequests > 0)
            HudBadge(text: '${b.pendingRequests} pending', color: AppColors.warning),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
