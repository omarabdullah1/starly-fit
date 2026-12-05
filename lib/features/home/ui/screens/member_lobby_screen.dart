import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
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
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../team/data/repositories/team_repository.dart';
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

  Future<void> _scanCoachQr(BuildContext context, Client client) async {
    final raw = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrScannerScreen(
          title: 'Scan Coach QR',
          hint: 'Scan a coach QR code to send a training join request',
        ),
      ),
    );
    if (raw == null || !context.mounted) return;
    final parsed = QrPayload.parseCoachJoin(raw);
    if (parsed == null) {
      showHudSnack(context, 'Invalid coach QR code.', error: true);
      return;
    }
    final trainer = await getIt<TeamRepository>().getUser(parsed.trainerId);
    if (!context.mounted) return;
    if (trainer == null || !trainer.active) {
      showHudSnack(context, 'Coach account not found or inactive.', error: true);
      return;
    }

    var trainingType = TrainingType.oneToOne;
    final noteCtrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            20.h,
            20.w,
            MediaQuery.viewInsetsOf(ctx).bottom + 24.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('JOIN COACH ${trainer.name.toUpperCase()}', style: AppTypography.hudHeadline),
              SizedBox(height: 6.h),
              Text(
                'Your coach will accept the request and set your package before you choose a payment method.',
                style: AppTypography.caption,
              ),
              SizedBox(height: 14.h),
              Text('TRAINING PREFERENCE', style: AppTypography.hudLabel),
              SizedBox(height: 8.h),
              Row(
                children: [
                  for (final t in TrainingType.values) ...[
                    Expanded(
                      child: HudCard(
                        highlighted: trainingType == t,
                        onTap: () => setSheet(() => trainingType = t),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: Center(
                          child: Text(
                            t.label.toUpperCase(),
                            style: AppTypography.hudLabel.copyWith(
                              color: trainingType == t
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (t != TrainingType.values.last) SizedBox(width: 10.w),
                  ],
                ],
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(hintText: 'Note for coach (optional)'),
              ),
              SizedBox(height: 16.h),
              NeonButton(
                label: 'Send Join Request',
                icon: Icons.person_add_alt_1_rounded,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (sent != true || !context.mounted) return;

    final actor = getIt<SessionStore>().requireUser;
    final res = await getIt<RequestsRepository>().createCoachJoinRequest(
      trainer: trainer,
      client: client,
      actor: actor,
      trainingType: trainingType,
      note: note.isEmpty ? null : note,
    );
    if (!context.mounted) return;
    res.when(
      success: (_) => showHudSnack(
        context,
        'Join request sent to ${trainer.name}! Check Requests once accepted to pick payment.',
      ),
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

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
        final activePlans = client.allPlans.where((p) => p.subscriptionStatus.isActive).toList();
        final totalRemaining = activePlans.fold<int>(0, (s, p) => s + p.remainingSessions);
        final totalPackage = activePlans.fold<int>(0, (s, p) => s + p.packageSessions);
        final primaryTid = activePlans.firstOrNull?.trainerId;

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
                  tooltip: 'Add Coach via QR',
                  onPressed: () => _scanCoachQr(context, client),
                  icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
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
            if (activePlans.isEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: HudNotice(
                  icon: Icons.hourglass_top_rounded,
                  color: AppColors.warning,
                  title: 'Pending Coach Acceptance',
                  message:
                      'Wait for your coach to accept your request in Requests, then tap the accepted request to choose payment. You can also scan another coach QR.',
                  actions: Padding(
                    padding: EdgeInsets.all(10.r),
                    child: NeonButton(
                      label: 'Scan Coach QR',
                      icon: Icons.qr_code_scanner_rounded,
                      height: 42.h,
                      onPressed: () => _scanCoachQr(context, client),
                    ),
                  ),
                ),
              )
            else ...[
              HudCard(
                highlighted: totalRemaining <= 1,
                padding: EdgeInsets.all(12.r),
                child: Row(
                  children: [
                    Icon(
                      Icons.card_membership_rounded,
                      color: totalRemaining > 0 ? AppColors.success : AppColors.danger,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activePlans.length > 1
                                ? 'SUBSCRIPTIONS (${activePlans.length} COACHES)'
                                : 'SUBSCRIPTION',
                            style: AppTypography.hudLabel,
                          ),
                          Text(
                            totalPackage > 0
                                ? '$totalRemaining / $totalPackage sessions left'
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
                      onPressed: () => context.push(AppRoutes.renewal, extra: primaryTid),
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
            SectionHeader(
              title: 'My Coaches',
              trailing: '${state.trainers.length} active',
            ),
            if (state.trainers.isEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 12.h),
                child: HudNotice(
                  icon: Icons.sports_rounded,
                  title: 'No subscribed coaches yet',
                  message: 'Scan any coach QR code to train with one or multiple coaches.',
                  actions: Padding(
                    padding: EdgeInsets.all(10.r),
                    child: NeonButton(
                      label: 'Add Coach via QR',
                      icon: Icons.qr_code_scanner_rounded,
                      height: 42.h,
                      onPressed: () => _scanCoachQr(context, client),
                    ),
                  ),
                ),
              )
            else ...[
              for (var i = 0; i < state.trainers.length; i++) ...[
                _CoachCard(
                  coach: state.trainers[i],
                  plan: client.planFor(state.trainers[i].uid),
                  defaultType: client.trainingType,
                ).hudIn(4 + i),
                SizedBox(height: 10.h),
              ],
              NeonButton(
                label: 'Add Another Coach via QR',
                icon: Icons.qr_code_scanner_rounded,
                variant: NeonVariant.ghost,
                height: 42.h,
                onPressed: () => _scanCoachQr(context, client),
              ),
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
              child: Builder(
                builder: (_) {
                  final coachCount = client.allTrainerIds.length;
                  return GymicsCrest(
                    initials: client.initials,
                    badge: 'LVL ${client.level}',
                    subtitle: coachCount == 0
                        ? 'Pending Join'
                        : '$coachCount ${coachCount == 1 ? 'Coach' : 'Coaches'}',
                    size: 120.r,
                  );
                },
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
  const _CoachCard({
    required this.coach,
    required this.plan,
    required this.defaultType,
  });

  final AppUser coach;
  final CoachSubscription? plan;
  final TrainingType defaultType;

  @override
  Widget build(BuildContext context) {
    final days = coach.schedule.days.map((d) => DateX.weekdayNames[d]).join(' · ');
    final type = plan?.trainingType ?? defaultType;
    final rem = plan?.remainingSessions ?? 0;
    final pkg = plan?.packageSessions ?? 0;
    return HudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(initials: coach.initials, gender: coach.gender, online: true),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(coach.name, style: AppTypography.title),
                    SizedBox(height: 2.h),
                    Text(days, style: AppTypography.caption),
                    Text(
                      '${DateX.hourLabel(coach.schedule.startHour)} – ${DateX.hourLabel(coach.schedule.endHour)}',
                      style: AppTypography.caption.copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              HudBadge(text: type.short),
            ],
          ),
          SizedBox(height: 10.h),
          const Divider(height: 1, color: AppColors.border),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  pkg > 0 ? '$rem / $pkg sessions left' : 'Active plan',
                  style: AppTypography.caption.copyWith(
                    color: rem > 0 ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              NeonButton(
                label: 'Renew',
                icon: Icons.autorenew_rounded,
                expand: false,
                height: 34.h,
                onPressed: () => context.push(AppRoutes.renewal, extra: coach.uid),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
