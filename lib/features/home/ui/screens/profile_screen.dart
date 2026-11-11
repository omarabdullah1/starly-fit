import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/avatar_stage.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/logic/auth_cubit.dart';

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
          if (role.isTrainer)
            _Action(
              Icons.schedule_rounded,
              'My schedule & breaks',
              'Working days, hours, cover trainers',
              () => context.push(AppRoutes.schedulePath(user.uid)),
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
          if (role.isManager || role.isDirector)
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
              child: AvatarStage(gender: user.gender, height: 220.h),
            ),
            SizedBox(height: 12.h),
            Center(child: Text(user.name, style: AppTypography.hudHeadline)),
            SizedBox(height: 6.h),
            Center(
              child: HudBadge(text: role.label, icon: Icons.shield_rounded),
            ),
            SizedBox(height: 18.h),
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
