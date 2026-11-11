import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'segmented_bar.dart';

/// "LVL 1 ▬▬▬▬ 100/500 XP | COINS 100" header card from the HUD design.
class LevelHeader extends StatelessWidget {
  const LevelHeader({
    super.key,
    required this.level,
    required this.xp,
    required this.xpMax,
    this.sideLabel,
    this.sideValue,
    this.sideIcon = Icons.bolt_rounded,
  });

  final int level;
  final int xp;
  final int xpMax;
  final String? sideLabel;
  final String? sideValue;
  final IconData sideIcon;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _box(
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Text(
                        'LVL $level',
                        style: AppTypography.hudLabel.copyWith(color: AppColors.textPrimary),
                      ),
                      const Spacer(),
                      Text(
                        '$xp/$xpMax XP',
                        style: AppTypography.hudLabel.copyWith(color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  SegmentedBar(progress: xpMax == 0 ? 0 : xp / xpMax),
                ],
              ),
            ),
          ),
          if (sideLabel != null) ...[
            SizedBox(width: 8.w),
            _box(
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sideLabel!.toUpperCase(), style: AppTypography.hudLabel),
                  SizedBox(height: 4.h),
                  Row(
                    children: [
                      Icon(sideIcon, size: 14.r, color: AppColors.primary),
                      SizedBox(width: 4.w),
                      Text(sideValue ?? '-', style: AppTypography.label),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _box(Widget child) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(8.r),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}
