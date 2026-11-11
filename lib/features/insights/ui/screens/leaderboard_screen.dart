import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../logic/insights_cubit.dart';
import '../../logic/insights_state.dart';
import '../widgets/leaderboard_view.dart';

/// Full leaderboards: trainers (member improvement) and members.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<InsightsCubit>(param1: getIt<SessionStore>().requireUser),
      child: HudScaffold(
        title: 'Leaderboard',
        body: BlocBuilder<InsightsCubit, InsightsState>(
          builder: (context, state) {
            final data = state.data;
            if (state.status.isLoading && data == null) return const LoadingView();
            if (data == null) {
              return ErrorView(
                message: state.error ?? 'Failed',
                onRetry: context.read<InsightsCubit>().load,
              );
            }
            final entries = _tab == 0 ? data.trainerBoard : data.memberBoard;
            return ListView(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 40.h),
              children: [
                HudToggle(
                  options: const ['Trainers', 'Members'],
                  selected: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                SizedBox(height: 8.h),
                Text(
                  _tab == 0
                      ? 'Score = average member progress + sessions delivered this month.'
                      : 'Score = fat lost ×4 + muscle gained ×5 + sessions + check-ins.',
                  style: AppTypography.caption,
                ),
                SizedBox(height: 20.h),
                LeaderboardView(
                  key: ValueKey(_tab),
                  entries: entries,
                  onTap: _tab == 1
                      ? (e) => context.push(AppRoutes.clientDetails(e.id))
                      : (e) => context.push(AppRoutes.crewDetails(e.id)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
