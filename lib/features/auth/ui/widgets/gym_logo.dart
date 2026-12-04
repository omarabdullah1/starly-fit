import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

/// App mark: dumbbell inside a glowing tilted gold badge.
class GymLogo extends StatelessWidget {
  const GymLogo({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: const [BoxShadow(color: AppColors.glow, blurRadius: 24)],
      ),
      child: Transform.rotate(
        angle: -math.pi / 4,
        child: Icon(Icons.fitness_center_rounded, size: size * 0.56, color: AppColors.onPrimary),
      ),
    );
  }
}

/// Brand wordmark matching the GYMICS banner ("G[Y]MICS" with gold Y + tagline).
class GymicsWordmark extends StatelessWidget {
  const GymicsWordmark({
    super.key,
    this.fontSize = 36,
    this.showTagline = true,
    this.centered = true,
  });

  final double fontSize;
  final bool showTagline;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.hudDisplay.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: 2.0,
      height: 1.0,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: style,
            children: [
              const TextSpan(text: 'G', style: TextStyle(color: AppColors.textPrimary)),
              TextSpan(text: 'Y', style: const TextStyle(color: AppColors.primary)),
              const TextSpan(text: 'MICS', style: TextStyle(color: AppColors.textPrimary)),
            ],
          ),
        ),
        if (showTagline) ...[
          SizedBox(height: 8.h),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 18.w, height: 3.h, color: AppColors.primary),
              SizedBox(width: 8.w),
              Text(
                'FITNESS MANAGEMENT SYSTEM',
                style: AppTypography.hudLabel.copyWith(
                  fontSize: (fontSize * 0.25).clamp(8.5, 11.5),
                  fontStyle: FontStyle.normal,
                  letterSpacing: 2.2,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(width: 8.w),
              Container(width: 18.w, height: 3.h, color: AppColors.primary),
            ],
          ),
        ],
      ],
    );
  }
}
