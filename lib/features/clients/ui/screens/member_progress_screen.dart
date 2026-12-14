import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/level_header.dart';
import '../../../clients/data/models/client.dart';
import '../../../history/data/models/session_stats.dart';
import '../../../history/logic/session_history_state.dart';
import '../../../history/ui/widgets/history_body.dart';
import '../../../home/logic/member_home_cubit.dart';
import '../../../home/logic/member_home_state.dart';
import '../widgets/metric_chart.dart';
import '../widgets/metric_history_tile.dart';

/// Member progress: body metric trends, self check-ins and session history.
class MemberProgressScreen extends StatefulWidget {
  const MemberProgressScreen({super.key});

  @override
  State<MemberProgressScreen> createState() => _MemberProgressScreenState();
}

class _MemberProgressScreenState extends State<MemberProgressScreen> {
  int _tab = 0;
  StatsPeriod _period = StatsPeriod.all;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MemberHomeCubit, MemberHomeState>(
      builder: (context, state) {
        final client = state.client;
        if (client == null) return const LoadingView();
        return Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 140.h),
              children: [
                Text('PROGRESS', style: AppTypography.hudHeadline),
                Text(
                  'Log your InBody results — your coach sees every entry.',
                  style: AppTypography.caption,
                ),
                SizedBox(height: 12.h),
                HudToggle(
                  options: const ['Body', 'Sessions'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                SizedBox(height: 12.h),
                if (_tab == 0) ...[
                  LevelHeader(
                    level: client.level,
                    xp: client.xpInLevel,
                    xpMax: Client.xpPerLevel,
                    sideLabel: 'Streak',
                    sideValue: '${state.weekStreak} wk',
                    sideIcon: Icons.local_fire_department_rounded,
                  ),
                  SizedBox(height: 10.h),
                  HudCard(
                    padding: EdgeInsets.all(12.r),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniStat('Weight', BodyMath.fmt(client.weightKg, unit: 'kg')),
                        _MiniStat('BMI', BodyMath.fmt(client.bmi)),
                        _MiniStat('Body Fat', '${BodyMath.fmt(client.bodyFatPct)}%'),
                        _MiniStat('Muscle', BodyMath.fmt(client.muscleMassKg, unit: 'kg')),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                  MetricChartCard(metrics: state.metrics),
                  SectionHeader(title: 'Check-ins', trailing: '${state.metrics.length}'),
                  if (state.metrics.isEmpty)
                    const EmptyState(
                      icon: Icons.add_chart_rounded,
                      title: 'No check-ins yet',
                      message: 'Tap + to add your first InBody result.',
                    )
                  else
                    for (var i = 0; i < state.metrics.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: MetricHistoryTile(metric: state.metrics[i]).hudIn(i),
                      ),
                ] else
                  HistoryBody(
                    scope: HistoryScope.member,
                    sessions: state.sessions,
                    period: _period,
                    onPeriod: (p) => setState(() => _period = p),
                    clientId: client.id,
                    ownTrainerId: client.trainerId,
                  ),
              ],
            ),
            Positioned(
              right: 28.w,
              bottom: 110.h,
              child: DiamondButton(
                icon: Icons.add_rounded,
                tooltip: 'Add check-in',
                onPressed: () => context.push(AppRoutes.clientMetricPath(client.id), extra: client),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTypography.title.copyWith(fontSize: 14, color: AppColors.primary)),
        SizedBox(height: 2.h),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
