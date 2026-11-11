import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../auth/data/models/user_role.dart';
import '../../data/models/body_metric.dart';

/// History row for one dated InBody entry (expandable).
class MetricHistoryTile extends StatelessWidget {
  const MetricHistoryTile({super.key, required this.metric, this.onEdit, this.onDelete});

  final BodyMetric metric;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final m = metric;
    final byRole = m.enteredByRole == null ? null : UserRole.fromKey(m.enteredByRole);
    final chips = <(String, String)>[
      if (m.weightKg != null) ('Weight', BodyMath.fmt(m.weightKg, unit: 'kg')),
      if (m.bmi != null) ('BMI', BodyMath.fmt(m.bmi)),
      if (m.bodyFatPct != null) ('Fat', '${BodyMath.fmt(m.bodyFatPct)}%'),
      if (m.muscleMassKg != null) ('Muscle', BodyMath.fmt(m.muscleMassKg, unit: 'kg')),
      if (m.bodyWaterKg != null) ('Water', BodyMath.fmt(m.bodyWaterKg, unit: 'kg')),
      if (m.visceralFat != null) ('Visceral', BodyMath.fmt(m.visceralFat)),
      if (m.bmr != null) ('BMR', BodyMath.fmt(m.bmr, unit: 'kcal')),
      if (m.proteinKg != null) ('Protein', BodyMath.fmt(m.proteinKg, unit: 'kg')),
      if (m.mineralKg != null) ('Mineral', BodyMath.fmt(m.mineralKg, unit: 'kg')),
      if (m.waistHipRatio != null) ('WHR', BodyMath.fmt(m.waistHipRatio, digits: 2)),
      if (m.inbodyScore != null) ('Score', BodyMath.fmt(m.inbodyScore)),
    ];

    return HudCard(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 6.w, 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateX.pretty(m.date).toUpperCase(),
                style: AppTypography.hudTitle.copyWith(fontSize: 13.5),
              ),
              const Spacer(),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  color: AppColors.surfaceHigh,
                  icon: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary),
                  onSelected: (v) => v == 'edit' ? onEdit?.call() : onDelete?.call(),
                  itemBuilder: (_) => [
                    if (onEdit != null) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (onDelete != null)
                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          if (m.enteredByName != null)
            Text(
              'by ${m.enteredByName}${byRole == null ? '' : ' · ${byRole.label}'}',
              style: AppTypography.caption,
            ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              for (final c in chips)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(text: '${c.$1} ', style: AppTypography.caption),
                        TextSpan(
                          text: c.$2,
                          style: AppTypography.label.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (m.notes != null && m.notes!.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(m.notes!, style: AppTypography.bodyMedium),
          ],
        ],
      ),
    );
  }
}
