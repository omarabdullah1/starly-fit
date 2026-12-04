import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Segmented tab switch ("STATS | GOAL & STREAK").
class HudToggle extends StatelessWidget {
  const HudToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) SizedBox(width: 8.w),
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (i == selected) return;
                HapticFeedback.selectionClick();
                onChanged(i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                height: 34.h,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6.r),
                  color: i == selected ? AppColors.primarySoft : AppColors.surface,
                  border: Border.all(color: i == selected ? AppColors.primary : AppColors.border),
                  boxShadow: i == selected
                      ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.18), blurRadius: 10)]
                      : null,
                ),
                child: Text(
                  options[i].toUpperCase(),
                  style: AppTypography.hudLabel.copyWith(
                    color: i == selected ? AppColors.textPrimary : AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Horizontally scrolling filter chips ("ALL | STRENGTH | ENDURANCE").
class HudChipBar extends StatelessWidget {
  const HudChipBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.padding,
  });

  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34.h,
      child: ListView.separated(
        padding: padding ?? EdgeInsets.symmetric(horizontal: 20.w),
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, i) {
          final active = i == selected;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(i);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6.r),
                color: active ? AppColors.primarySoft : AppColors.surface,
                border: Border.all(color: active ? AppColors.primary : AppColors.border),
              ),
              child: Text(
                options[i].toUpperCase(),
                style: AppTypography.hudLabel.copyWith(
                  color: active ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
