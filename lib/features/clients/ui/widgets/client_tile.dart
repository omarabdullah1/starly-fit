import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../data/models/client.dart';

/// Member row in the crew list with subscription & transfer indicators.
class ClientTile extends StatelessWidget {
  const ClientTile({
    super.key,
    required this.client,
    required this.onTap,
    this.showTrainer = false,
    this.forTrainerId,
  });

  final Client client;
  final VoidCallback onTap;
  final bool showTrainer;
  final String? forTrainerId;

  @override
  Widget build(BuildContext context) {
    final plans = client.allPlans;
    final plan = forTrainerId != null
        ? client.planFor(forTrainerId!)
        : (plans.length == 1 ? plans.first : null);
    final isMultiCoach = forTrainerId == null && plans.length > 1;
    final status = plan?.subscriptionStatus ?? client.subscriptionStatus;
    final pkg = plan?.packageSessions ?? client.packageSessions;
    final rem = plan?.remainingSessions ?? client.remainingSessions;
    final type = plan?.trainingType ?? client.trainingType;
    final isGroup = type == TrainingType.group;
    return HudCard(
      onTap: onTap,
      highlighted: status.isPending || client.hasTransferRequest,
      accent: client.hasTransferRequest
          ? AppColors.warning
          : status.isPending
          ? AppColors.info
          : null,
      padding: EdgeInsets.all(12.r),
      child: Row(
        children: [
          InitialsAvatar(
            initials: client.initials,
            gender: client.gender,
            online: status.isActive,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        client.name,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (client.hasTransferRequest) ...[
                      SizedBox(width: 6.w),
                      const HudBadge(
                        text: 'Transfer Req',
                        color: AppColors.warning,
                        icon: Icons.swap_horiz_rounded,
                      ),
                    ],
                    if (status.isPending) ...[
                      SizedBox(width: 6.w),
                      const HudBadge(text: 'Pending', color: AppColors.info),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  [
                    if (!isMultiCoach)
                      if (pkg > 0) '$rem/$pkg left' else 'No plan',
                    if (client.bmi != null) 'BMI ${BodyMath.fmt(client.bmi)}',
                    '${client.sessionsCompleted} done',
                    if (showTrainer && isMultiCoach)
                      '${plans.length} coaches'
                    else if (showTrainer && client.trainerName != null)
                      client.trainerName!,
                  ].join(' · '),
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isMultiCoach) ...[
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 4.h,
                    children: [
                      for (final p in plans)
                        HudBadge(
                          text:
                              '${(p.trainerName ?? 'Coach').split(' ').first}: '
                              '${p.trainingType.short}'
                              '${p.packageSessions > 0 ? ' (${p.remainingSessions}/${p.packageSessions})' : ''}',
                          color: p.trainingType == TrainingType.group
                              ? AppColors.violet
                              : AppColors.primary,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!isMultiCoach)
            HudBadge(
              text: type.short,
              color: isGroup ? AppColors.violet : AppColors.primary,
            ),
          SizedBox(width: 4.w),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
