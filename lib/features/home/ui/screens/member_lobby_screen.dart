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
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../requests/logic/requests_cubit.dart';
import '../../../requests/logic/requests_state.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../logic/member_home_cubit.dart';
import '../../logic/member_home_state.dart';

/// Simplified Member Home inspired by Fitness Time:
/// compact header, 2 summary cards (Membership & Next Session),
/// and a clean 2x2 grid of 4 main actions.
class MemberLobbyScreen extends StatefulWidget {
  const MemberLobbyScreen({
    super.key,
    required this.onBook,
    required this.onRequests,
    required this.onProgress,
  });

  final VoidCallback onBook;
  final VoidCallback onRequests;
  final VoidCallback onProgress;

  @override
  State<MemberLobbyScreen> createState() => _MemberLobbyScreenState();
}

class _MemberLobbyScreenState extends State<MemberLobbyScreen> {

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

  void _showCoachesSheet(BuildContext context, MemberHomeState state, Client client) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MY COACHES (${state.trainers.length})', style: AppTypography.hudHeadline),
              SizedBox(height: 12.h),
              if (state.trainers.isEmpty)
                const HudNotice(
                  icon: Icons.sports_rounded,
                  title: 'No subscribed coaches yet',
                  message: 'Scan any coach QR code to train with one or multiple coaches.',
                )
              else
                for (final coach in state.trainers) ...[
                  _CoachCard(
                    coach: coach,
                    plan: client.planFor(coach.uid),
                    defaultType: client.trainingType,
                  ),
                  SizedBox(height: 10.h),
                ],
              SizedBox(height: 6.h),
              NeonButton(
                label: 'Add Coach via QR',
                icon: Icons.qr_code_scanner_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  _scanCoachQr(context, client);
                },
              ),
            ],
          ),
        ),
      ),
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
        final nextSession = state.upcoming.firstOrNull;
        final passPayload = QrPayload.memberPass(client.id);

        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HI, ${client.name.split(' ').first.toUpperCase()}',
                        style: AppTypography.hudHeadline,
                      ),
                      if (client.createdAt != null)
                        Text('Joined ${DateX.pretty(client.createdAt!)}', style: AppTypography.caption),
                    ],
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
                    copyValue: passPayload,
                    qrWidget: QrImageView(data: passPayload, size: 200),
                  ),
                  icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                ),
              ],
            ).hudIn(0),
            SizedBox(height: 14.h),
            if (activePlans.isEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 14.h),
                child: HudNotice(
                  icon: Icons.hourglass_top_rounded,
                  color: AppColors.warning,
                  title: 'Pending Coach Acceptance',
                  message:
                      'Wait for your coach to accept your request, then tap it in Requests to choose payment.',
                  actions: Padding(
                    padding: EdgeInsets.all(10.r),
                    child: NeonButton(
                      label: 'Scan Coach QR',
                      icon: Icons.qr_code_scanner_rounded,
                      height: 40.h,
                      onPressed: () => _scanCoachQr(context, client),
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: HudCard(
                    highlighted: activePlans.isNotEmpty && totalRemaining <= 1,
                    onTap: () => context.push(AppRoutes.renewal, extra: primaryTid),
                    padding: EdgeInsets.all(14.r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.card_membership_rounded,
                              size: 18.r,
                              color: activePlans.isEmpty
                                  ? AppColors.warning
                                  : totalRemaining > 0
                                      ? AppColors.success
                                      : AppColors.danger,
                            ),
                            SizedBox(width: 6.w),
                            Text('MEMBERSHIP', style: AppTypography.hudLabel),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          activePlans.isEmpty
                              ? 'Pending'
                              : totalPackage > 0
                                  ? '$totalRemaining / $totalPackage'
                                  : 'Active',
                          style: AppTypography.number.copyWith(fontSize: 22),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          activePlans.isEmpty ? 'Awaiting plan' : 'Sessions left · Tap to renew',
                          style: AppTypography.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: HudCard(
                    highlighted: nextSession != null,
                    onTap: widget.onBook,
                    padding: EdgeInsets.all(14.r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.event_available_rounded, size: 18.r, color: AppColors.primary),
                            SizedBox(width: 6.w),
                            Text('NEXT SESSION', style: AppTypography.hudLabel),
                          ],
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          nextSession == null
                              ? 'None'
                              : DateX.hourLabel(nextSession.hour).toUpperCase(),
                          style: AppTypography.number.copyWith(fontSize: 22),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          nextSession == null
                              ? 'Tap to book now'
                              : '${DateX.short(nextSession.startAt)} · ${nextSession.trainerName ?? 'Coach'}',
                          style: AppTypography.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ).hudIn(1),
            SizedBox(height: 16.h),
            BlocBuilder<RequestsCubit, RequestsState>(
              builder: (context, _) {
                final reqBadge = context.read<RequestsCubit>().actionable.length;
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12.h,
                  crossAxisSpacing: 12.w,
                  childAspectRatio: 1.15,
                  children: [
                    _QuickActionTile(
                      icon: Icons.calendar_month_rounded,
                      title: 'Booking',
                      subtitle: '${state.upcoming.length} upcoming',
                      color: AppColors.primary,
                      onTap: widget.onBook,
                    ),
                    _QuickActionTile(
                      icon: Icons.insights_rounded,
                      title: 'My Progress',
                      subtitle: 'Lvl ${client.level} · ${state.weekStreak}wk streak',
                      color: AppColors.success,
                      onTap: widget.onProgress,
                    ),
                    _QuickActionTile(
                      icon: Icons.inbox_rounded,
                      title: 'Requests',
                      subtitle: reqBadge > 0 ? '$reqBadge waiting on you' : 'All caught up',
                      color: reqBadge > 0 ? AppColors.warning : AppColors.info,
                      badge: reqBadge,
                      onTap: widget.onRequests,
                    ),
                    _QuickActionTile(
                      icon: Icons.sports_rounded,
                      title: 'My Coaches',
                      subtitle: '${state.trainers.length} active · QR join',
                      color: AppColors.violet,
                      onTap: () => _showCoachesSheet(context, state, client),
                    ),
                  ],
                );
              },
            ).hudIn(2),
            if (nextSession != null) ...[
              const SectionHeader(title: 'Up Next'),
              _NextSession(state: state, onBook: widget.onBook).hudIn(3),
            ],
          ],
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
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
