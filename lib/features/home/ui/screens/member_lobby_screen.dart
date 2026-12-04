import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/level_header.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../../core/widgets/stat_ring.dart';
import '../../../clients/data/models/client.dart';
import '../../logic/member_home_cubit.dart';
import '../../logic/member_home_state.dart';

/// Member lobby — the "HI. JAMES" screen: level, avatar, stat rings,
/// streak and next session.
class MemberLobbyScreen extends StatefulWidget {
  const MemberLobbyScreen({super.key, required this.onBook});

  final VoidCallback onBook;

  @override
  State<MemberLobbyScreen> createState() => _MemberLobbyScreenState();
}

class _MemberLobbyScreenState extends State<MemberLobbyScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MemberHomeCubit, MemberHomeState>(
      builder: (context, state) {
        final client = state.client;
        if (state.status.isLoading || client == null) {
          return state.status == ViewStatus.failure
              ? ErrorView(message: state.error ?? 'Could not load profile')
              : const LoadingView();
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
          children: [
            if (client.createdAt != null)
              Text('Joined ${DateX.pretty(client.createdAt!)}', style: AppTypography.caption),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'HI. ${client.name.split(' ').first.toUpperCase()}',
                    style: AppTypography.hudHeadline,
                  ),
                ),
                IconButton(
                  tooltip: 'My Pass QR',
                  onPressed: () => showQrDialog(
                    context,
                    title: 'My Member QR',
                    subtitle: 'Show this code to your coach to activate your plan or check in.',
                    qrWidget: QrImageView(
                      data: QrPayload.memberPass(client.id),
                      size: 200,
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                ),
              ],
            ).hudIn(0),
            SizedBox(height: 10.h),
            if (client.subscriptionStatus.isPending)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: HudNotice(
                  icon: Icons.hourglass_top_rounded,
                  color: AppColors.warning,
                  title: 'Awaiting Coach Activation',
                  message:
                      'Your account is ready! Show your Member QR to your coach to assign your session plan.',
                  actions: Padding(
                    padding: EdgeInsets.all(10.r),
                    child: NeonButton(
                      label: 'Show My QR Code',
                      icon: Icons.qr_code_2_rounded,
                      height: 42.h,
                      onPressed: () => showQrDialog(
                        context,
                        title: 'My Member QR',
                        subtitle: 'Show this code to your coach to activate your plan.',
                        qrWidget: QrImageView(
                          data: QrPayload.memberPass(client.id),
                          size: 200,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else ...[
              HudCard(
                highlighted: client.remainingSessions <= 1,
                padding: EdgeInsets.all(12.r),
                child: Row(
                  children: [
                    Icon(
                      Icons.card_membership_rounded,
                      color: client.remainingSessions > 0 ? AppColors.success : AppColors.danger,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SUBSCRIPTION', style: AppTypography.hudLabel),
                          Text(
                            client.packageSessions > 0
                                ? '${client.remainingSessions} / ${client.packageSessions} sessions left'
                                : 'Active Membership',
                            style: AppTypography.title.copyWith(fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                    NeonButton(
                      label: 'Renew',
                      icon: Icons.autorenew_rounded,
                      expand: false,
                      height: 36.h,
                      onPressed: () => context.push(AppRoutes.renewal),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],
            LevelHeader(
              level: client.level,
              xp: client.xpInLevel,
              xpMax: Client.xpPerLevel,
              sideLabel: 'Streak',
              sideValue: '${state.weekStreak} wk',
              sideIcon: Icons.local_fire_department_rounded,
            ).hudIn(1),
            SizedBox(height: 12.h),
            HudToggle(
              options: const ['Stats', 'Goal & Streak'],
              selected: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            SizedBox(height: 8.h),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: _tab == 0
                  ? _StatsStage(key: const ValueKey('stats'), client: client)
                  : _GoalStage(key: const ValueKey('goal'), state: state),
            ),
            SectionHeader(title: 'Next Session', trailing: '${state.upcoming.length} booked'),
            _NextSession(state: state, onBook: widget.onBook).hudIn(3),
            if (state.trainer != null) ...[
              const SectionHeader(title: 'Your Coach'),
              _CoachCard(state: state).hudIn(4),
            ],
          ],
        );
      },
    );
  }
}

class _StatsStage extends StatelessWidget {
  const _StatsStage({super.key, required this.client});

  final Client client;

  @override
  Widget build(BuildContext context) {
    final bmi = client.bmi;
    final rings = [
      StatRing(
        icon: Icons.monitor_weight_outlined,
        caption: BodyMath.fmt(client.weightKg, unit: 'kg'),
        progress: client.weightKg == null ? 0 : 0.7,
      ),
      StatRing(
        icon: Icons.speed_rounded,
        caption: 'BMI ${BodyMath.fmt(bmi)}',
        progress: bmi == null ? 0 : (1 - (bmi - 22).abs() / 15).clamp(0.05, 1),
      ),
      StatRing(
        icon: Icons.water_drop_outlined,
        caption: 'Fat ${BodyMath.fmt(client.bodyFatPct)}%',
        progress: client.bodyFatPct == null ? 0 : (1 - client.bodyFatPct! / 50).clamp(0.05, 1),
        color: AppColors.warning,
      ),
      StatRing(
        icon: Icons.fitness_center_rounded,
        caption: 'Mus ${BodyMath.fmt(client.muscleMassKg)}',
        progress: client.muscleMassKg == null || client.weightKg == null
            ? 0
            : (client.muscleMassKg! / (client.weightKg! * 0.5)).clamp(0.05, 1),
      ),
      StatRing(
        icon: Icons.sports_gymnastics_rounded,
        caption: 'Lvl ${client.sessionsCompleted ~/ 10 + 1}',
        progress: (client.sessionsCompleted % 10) / 10,
      ),
      StatRing(
        icon: Icons.track_changes_rounded,
        caption: '${client.metricsCount} logs',
        progress: (client.metricsCount % 10) / 10,
        color: AppColors.violet,
      ),
    ];
    return SizedBox(
      height: 320.h,
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 3; i++)
                rings[i].animate(delay: (120 * i).ms).fadeIn().slideX(begin: -0.4),
            ],
          ),
          Expanded(
            child: Center(
              child: GymicsCrest(
                initials: client.initials,
                badge: 'LVL ${client.level}',
                subtitle: client.trainingType.label,
                size: 120.r,
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 3; i < 6; i++)
                rings[i].animate(delay: (120 * (i - 3)).ms).fadeIn().slideX(begin: 0.4),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalStage extends StatelessWidget {
  const _GoalStage({super.key, required this.state});

  final MemberHomeState state;

  static const weeklyGoal = 3;

  @override
  Widget build(BuildContext context) {
    final client = state.client!;
    final done = state.sessionsThisWeek >= weeklyGoal;
    return SizedBox(
      height: 320.h,
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: GymicsCrest(
                initials: client.initials,
                badge: '${state.weekStreak} WK STREAK',
                subtitle: '${client.sessionsCompleted} sessions',
                size: 126.r,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          SizedBox(
            width: 150.w,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HudCard(
                  highlighted: done,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text('Weekly goal', style: AppTypography.caption)),
                          Icon(
                            Icons.emoji_events_rounded,
                            color: done ? AppColors.primary : AppColors.textHint,
                            size: 26.r,
                          ),
                        ],
                      ),
                      Text(
                        done ? 'DONE' : '${state.sessionsThisWeek}/$weeklyGoal',
                        style: AppTypography.number.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                ).hudIn(0),
                SizedBox(height: 8.h),
                _streakTile(
                  'Current streak',
                  '${state.weekStreak} weeks',
                  Icons.local_fire_department_rounded,
                ).hudIn(1),
                SizedBox(height: 8.h),
                _streakTile(
                  'Sessions done',
                  '${client.sessionsCompleted}',
                  Icons.verified_rounded,
                ).hudIn(2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _streakTile(String label, String value, IconData icon) => HudCard(
    padding: EdgeInsets.all(12.r),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption),
        SizedBox(height: 4.h),
        Row(
          children: [
            Expanded(
              child: Text(
                value.toUpperCase(),
                style: AppTypography.hudTitle.copyWith(color: AppColors.primary),
              ),
            ),
            Icon(icon, size: 18.r, color: AppColors.primary),
          ],
        ),
      ],
    ),
  );
}

class _NextSession extends StatelessWidget {
  const _NextSession({required this.state, required this.onBook});

  final MemberHomeState state;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final upcoming = state.upcoming;
    if (upcoming.isEmpty) {
      return HudNotice(
        icon: Icons.event_available_rounded,
        title: 'No session booked',
        message: 'Pick a free hour in your coach\'s calendar.',
        actions: Padding(
          padding: EdgeInsets.all(10.r),
          child: NeonButton(label: 'Book now', onPressed: onBook, height: 42.h),
        ),
      );
    }
    final s = upcoming.first;
    return HudCard(
      highlighted: true,
      child: Row(
        children: [
          _DateBadge(date: s.startAt),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateX.hourRange(s.hour).toUpperCase(), style: AppTypography.hudTitle),
                SizedBox(height: 4.h),
                Text(
                  'with ${s.trainerName ?? 'your coach'}'
                  '${s.originalTrainerId != null ? ' (cover)' : ''}'
                  '${s.isPendingFor(state.client!.id) ? ' · awaiting approval' : ''}',
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
          HudBadge(
            text: s.type == TrainingType.group
                ? 'Group ${s.clientIds.length}/${s.capacity}'
                : '1:1',
            color: s.type == TrainingType.group ? AppColors.violet : AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54.r,
      padding: EdgeInsets.symmetric(vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: AppColors.primaryMuted),
      ),
      child: Column(
        children: [
          Text(DateX.dayName(date).toUpperCase(), style: AppTypography.hudLabel),
          Text('${date.day}', style: AppTypography.number.copyWith(fontSize: 22)),
        ],
      ),
    );
  }
}

class _CoachCard extends StatelessWidget {
  const _CoachCard({required this.state});

  final MemberHomeState state;

  @override
  Widget build(BuildContext context) {
    final t = state.trainer!;
    final days = t.schedule.days.map((d) => DateX.weekdayNames[d]).join(' · ');
    return HudCard(
      child: Row(
        children: [
          InitialsAvatar(initials: t.initials, gender: t.gender, online: true),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.name, style: AppTypography.title),
                SizedBox(height: 2.h),
                Text(days, style: AppTypography.caption),
                Text(
                  '${DateX.hourLabel(t.schedule.startHour)} – ${DateX.hourLabel(t.schedule.endHour)}',
                  style: AppTypography.caption.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
          HudBadge(text: state.client!.trainingType.short),
        ],
      ),
    );
  }
}
