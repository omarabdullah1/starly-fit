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
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../auth/logic/auth_cubit.dart';
import '../../../clients/data/models/client.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../team/ui/widgets/coach_join_qr_helper.dart';
import '../../logic/member_home_cubit.dart';
import '../../logic/member_home_state.dart';

/// Shared profile tab for every role with role-specific shortcuts.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = getIt<SessionStore>();
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final user = session.user;
        if (user == null) return const SizedBox.shrink();
        final role = user.role;
        final actions = <_Action>[
          if (!role.isCrew)
            _Action(
              Icons.autorenew_rounded,
              'Renew subscription',
              'Choose package & payment method',
              () => context.push(AppRoutes.renewal),
            ),
          if (role.isTrainer)
            _Action(
              Icons.qr_code_2_rounded,
              'My Coach QR',
              'New members scan to join you',
              () => showQrDialog(
                context,
                title: 'My Coach QR',
                subtitle: 'Have new members scan this code to register under you.',
                qrWidget: QrImageView(
                  data: QrPayload.coachJoin(
                    trainerId: user.uid,
                    branchId: user.branchId ?? '',
                    trainerName: user.name,
                  ),
                  size: 200,
                ),
              ),
            ),
          if (role.isTrainer)
            _Action(
              Icons.qr_code_scanner_rounded,
              'Scan Member QR',
              'Activate plan or confirm check-in',
              () async {
                final raw = await scanQrCode(
                  context,
                  title: 'Scan Member QR',
                  hint: 'Scan member QR to open profile & activation.',
                );
                if (raw == null || !context.mounted) return;
                final cid = QrPayload.parseMemberPass(raw);
                if (cid == null) {
                  showHudSnack(context, 'Invalid member QR code.', error: true);
                  return;
                }
                context.push(AppRoutes.clientDetails(cid));
              },
            ),
          if (role.isTrainer && !user.discount15Unlocked)
            _Action(
              Icons.percent_rounded,
              'Request 15% discount unlock',
              'Ask the Director for 15% discount tier',
              () async {
                final ok = await confirmHud(
                  context,
                  title: 'Request 15% Discount',
                  message: 'Send an unlock request to the Fitness Director?',
                  confirm: 'Send',
                );
                if (!ok) return;
                final res = await getIt<RequestsRepository>().createDiscountUnlockRequest(
                  trainer: user,
                );
                if (context.mounted) {
                  res.when(
                    success: (_) => showHudSnack(context, 'Request sent to Director'),
                    failure: (e) => showHudSnack(context, e, error: true),
                  );
                }
              },
            ),
          if (role.isTrainer || role.isAssistant)
            _Action(
              Icons.track_changes_rounded,
              'My Target & Details',
              'Monthly goal, achieved revenue & monthly activity log',
              () => context.push(AppRoutes.trainerTargetPath(user.uid)),
            ),
          if (role.canSeeInsights)
            _Action(
              Icons.track_changes_rounded,
              'Target Board',
              'Targets, trainer allocation & members',
              () => context.push(AppRoutes.targets),
            ),
          if (role.isManager || role.isDirector)
            _Action(
              Icons.qr_code_2_rounded,
              'Coach Join QR',
              'Let new coaches scan to apply to your branch',
              () => showCoachJoinQrDialog(context, viewer: user),
            ),
          if (role.isDirector || role.isManager)
            _Action(
              Icons.picture_as_pdf_rounded,
              'PDF Reports',
              'Sales, targets, coaches, attendance & sessions',
              () => context.push(AppRoutes.reports),
            ),
          if (role.isDirector)
            _Action(
              Icons.payments_rounded,
              'InstaPay & Package Pricing',
              'Set InstaPay link & session prices',
              () => context.push(AppRoutes.directorSettings),
            ),
          if (role.isTrainer)
            _Action(
              Icons.schedule_rounded,
              'My schedule & shifts',
              'Shift window, hours, cover trainers',
              () => context.push(AppRoutes.schedulePath(user.uid)),
            ),
          if (role.isTrainer)
            _Action(
              Icons.history_rounded,
              'My sessions history',
              'Sessions, members and counts',
              () => context.push(AppRoutes.trainerHistoryPath(user.uid), extra: 'My sessions'),
            ),
          if (role.canSeeInsights)
            _Action(
              Icons.query_stats_rounded,
              'Sessions by trainer',
              'Who trained how many members',
              () => context.push(AppRoutes.branchHistory),
            ),
          if (role.isCrew && !role.isDirector)
            _Action(
              Icons.beach_access_rounded,
              'Request leave',
              'Sent for approval',
              () => context.push(AppRoutes.leave),
            ),
          if (role.canSeeInsights)
            _Action(
              Icons.leaderboard_rounded,
              'Leaderboards',
              'Top trainers & members',
              () => context.push(AppRoutes.leaderboard),
            ),
          if (role.isManager || role.isAssistant)
            _Action(
              Icons.front_hand_rounded,
              'Breaks Board',
              'Live coach breaks & approvals',
              () => context.push(AppRoutes.breaks),
            ),
          if (role.isAssistant || role.isManager || role.isDirector)
            _Action(
              Icons.groups_rounded,
              'All members',
              'Browse member records',
              () => context.push(AppRoutes.clients),
            ),
          if (role.isDirector)
            _Action(
              Icons.store_mall_directory_rounded,
              'Branches',
              'Create & edit branches',
              () => context.push(AppRoutes.branches),
            ),
        ];

        return ListView(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
          children: [
            Text('PROFILE', style: AppTypography.hudHeadline),
            SizedBox(height: 4.h),
            Center(
              child: GymicsCrest(initials: user.initials, size: 112.r),
            ),
            SizedBox(height: 12.h),
            Center(child: Text(user.name, style: AppTypography.hudHeadline)),
            SizedBox(height: 6.h),
            Center(
              child: HudBadge(text: role.label, icon: Icons.shield_rounded),
            ),
            SizedBox(height: 18.h),
            if (!role.isCrew) ...[const _MemberTrainingCard(), SizedBox(height: 12.h)],
            HudCard(
              child: Column(
                children: [
                  if (user.email != null && role.isCrew)
                    _InfoRow(Icons.alternate_email_rounded, 'Email', user.email!),
                  if (user.phone != null)
                    _InfoRow(Icons.phone_iphone_rounded, 'Phone', user.phone!),
                  _InfoRow(Icons.wc_rounded, 'Gender', user.gender.label),
                  if (role.isCrew && !role.isDirector)
                    _InfoRow(
                      Icons.access_time_rounded,
                      'Shift',
                      '${user.schedule.days.map((d) => DateX.weekdayNames[d]).join(' ')} · '
                          '${DateX.hourLabel(user.schedule.startHour)}–${DateX.hourLabel(user.schedule.endHour)}',
                    ),
                  if (role.isAssistant) ...[
                    _InfoRow(
                      Icons.verified_user_rounded,
                      'Final off-day approval',
                      user.permissions.finalApproveOffDay ? 'Granted' : 'Needs manager',
                    ),
                    _InfoRow(
                      Icons.front_hand_rounded,
                      'Appoint break approvers',
                      user.permissions.delegateBreakApprover ? 'Granted' : 'Not granted',
                    ),
                  ],
                ],
              ),
            ).hudIn(1),
            if (actions.isNotEmpty) ...[
              const SectionHeader(title: 'Shortcuts'),
              for (var i = 0; i < actions.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: HudCard(
                    onTap: actions[i].onTap,
                    child: Row(
                      children: [
                        Icon(actions[i].icon, color: AppColors.primary, size: 22.r),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(actions[i].title, style: AppTypography.label),
                              Text(actions[i].subtitle, style: AppTypography.caption),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                      ],
                    ),
                  ).hudIn(i + 2),
                ),
            ],
            SizedBox(height: 18.h),
            NeonButton(
              label: 'Log out',
              icon: Icons.logout_rounded,
              variant: NeonVariant.danger,
              onPressed: () async {
                final ok = await confirmHud(
                  context,
                  title: 'Log out',
                  message: 'End your session on this device?',
                  confirm: 'Log out',
                  danger: true,
                );
                if (ok) await getIt<AuthCubit>().logout();
              },
            ),
          ],
        );
      },
    );
  }
}

class _Action {
  const _Action(this.icon, this.title, this.subtitle, this.onTap);

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 7.h),
      child: Row(
        children: [
          Icon(icon, size: 18.r, color: AppColors.textSecondary),
          SizedBox(width: 10.w),
          Text(label, style: AppTypography.caption),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Member's training type per subscribed coach.
class _MemberTrainingCard extends StatelessWidget {
  const _MemberTrainingCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MemberHomeCubit, MemberHomeState>(
      builder: (context, state) {
        final client = state.client;
        if (client == null) return const SizedBox.shrink();
        final plans = client.allPlans;
        if (plans.isEmpty) {
          return HudCard(
            highlighted: true,
            child: Row(
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
                  ),
                  child: Icon(Icons.hourglass_top_rounded, color: AppColors.warning, size: 22.r),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('COACH SUBSCRIPTIONS', style: AppTypography.hudLabel),
                      SizedBox(height: 2.h),
                      Text(
                        'No active coach plan yet',
                        style: AppTypography.title.copyWith(fontSize: 15),
                      ),
                      Text(
                        'Your training type (1:1 or Group) appears per coach after acceptance.',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final trainersById = {for (final t in state.trainers) t.uid: t};
        return HudCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TRAINING TYPE BY COACH', style: AppTypography.hudLabel),
              SizedBox(height: 10.h),
              for (var i = 0; i < plans.length; i++) ...[
                if (i > 0) ...[
                  SizedBox(height: 8.h),
                  const Divider(height: 1, color: AppColors.border),
                  SizedBox(height: 8.h),
                ],
                Builder(
                  builder: (_) {
                    final plan = plans[i];
                    final coach = trainersById[plan.trainerId];
                    final coachName = coach?.name ?? plan.trainerName ?? 'Coach';
                    final group = plan.trainingType == TrainingType.group;
                    final color = group ? AppColors.violet : AppColors.primary;
                    return Row(
                      children: [
                        Container(
                          width: 40.r,
                          height: 40.r,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(color: color.withValues(alpha: 0.45)),
                          ),
                          child: Icon(
                            group ? Icons.groups_rounded : Icons.person_rounded,
                            color: color,
                            size: 20.r,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(coachName, style: AppTypography.title.copyWith(fontSize: 15)),
                              Text(
                                plan.packageSessions > 0
                                    ? '${plan.remainingSessions}/${plan.packageSessions} sessions left'
                                    : plan.subscriptionStatus.label,
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        HudBadge(text: plan.trainingType.label, color: color),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
