import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../booking/data/models/training_session.dart';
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
                ] else ...[
                  SectionHeader(title: 'Session history', trailing: '${state.past.length}'),
                  if (state.past.isEmpty)
                    Text('No sessions yet.', style: AppTypography.caption)
                  else
                    for (var i = 0; i < state.past.length; i++)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: _SessionHistoryTile(session: state.past[i]).hudIn(i),
                      ),
                ],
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

class _SessionHistoryTile extends StatelessWidget {
  const _SessionHistoryTile({required this.session});

  final TrainingSession session;

  @override
  Widget build(BuildContext context) {
    final done = session.status == SessionStatus.completed;
    return HudCard(
      accent: done ? AppColors.success : AppColors.textHint,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateX.pretty(session.startAt).toUpperCase(),
                  style: AppTypography.hudTitle.copyWith(fontSize: 13),
                ),
                Text(
                  '${DateX.hourRange(session.hour)} · ${session.trainerName ?? ''}',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          HudBadge(
            text: done ? '+50 XP' : 'Unmarked',
            color: done ? AppColors.success : AppColors.textHint,
          ),
          SizedBox(width: 6.w),
          Text(BodyMath.fmt(session.clientIds.length.toDouble()), style: AppTypography.caption),
          const Icon(Icons.person_rounded, size: 14, color: AppColors.textHint),
        ],
      ),
    );
  }
}
