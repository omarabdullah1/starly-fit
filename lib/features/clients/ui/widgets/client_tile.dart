import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../data/models/client.dart';

/// Member row in the crew list ("Layla Ramsey · Lvl 2 · Current streak").
class ClientTile extends StatelessWidget {
  const ClientTile({
    super.key,
    required this.client,
    required this.onTap,
    this.showTrainer = false,
  });

  final Client client;
  final VoidCallback onTap;
  final bool showTrainer;

  @override
  Widget build(BuildContext context) {
    final isGroup = client.trainingType == TrainingType.group;
    return HudCard(
      onTap: onTap,
      padding: EdgeInsets.all(12.r),
      child: Row(
        children: [
          InitialsAvatar(initials: client.initials, gender: client.gender, online: client.hasPin),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(client.name, style: AppTypography.label.copyWith(fontSize: 14)),
                SizedBox(height: 2.h),
                Text(
                  [
                    'Lvl ${client.level}',
                    if (client.bmi != null) 'BMI ${BodyMath.fmt(client.bmi)}',
                    '${client.sessionsCompleted} sessions',
                    if (showTrainer && client.trainerName != null) client.trainerName!,
                  ].join(' · '),
                  style: AppTypography.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          HudBadge(
            text: client.trainingType.short,
            color: isGroup ? AppColors.violet : AppColors.primary,
          ),
          SizedBox(width: 4.w),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
