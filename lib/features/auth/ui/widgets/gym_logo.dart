import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// App mark: dumbbell inside a glowing tilted tile (matches the HUD badge).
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
