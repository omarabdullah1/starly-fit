import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';

/// Dashed neon progress bar (XP / onboarding steps). Fills with an
/// animated sweep.
class SegmentedBar extends StatelessWidget {
  const SegmentedBar({
    super.key,
    required this.progress,
    this.segments = 10,
    this.height,
    this.gap,
    this.color = AppColors.primary,
  });

  /// 0..1
  final double progress;
  final int segments;
  final double? height;
  final double? gap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final filled = value * segments;
        return Row(
          children: [
            for (var i = 0; i < segments; i++) ...[
              if (i > 0) SizedBox(width: gap ?? 4.w),
              Expanded(
                child: _Segment(
                  fill: (filled - i).clamp(0.0, 1.0),
                  height: height ?? 4.h,
                  color: color,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.fill, required this.height, required this.color});

  final double fill;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primaryMuted.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(2),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: fill,
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
            boxShadow: fill > 0
                ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 4)]
                : null,
          ),
        ),
      ),
    );
  }
}
