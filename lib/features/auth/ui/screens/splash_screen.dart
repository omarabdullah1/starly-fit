import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/segmented_bar.dart';
import '../../logic/auth_cubit.dart';
import '../widgets/gym_logo.dart';

/// Boot screen: restores the Firebase session while the logo animates.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Keep the intro visible for a beat even on fast restores.
    Future.wait([
      getIt<AuthCubit>().restore(),
      Future<void>.delayed(const Duration(milliseconds: 1400)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HudBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GymLogo(size: 84)
                  .animate()
                  .scale(begin: const Offset(0.6, 0.6), duration: 600.ms, curve: Curves.easeOutBack)
                  .fadeIn(),
              SizedBox(height: 20.h),
              Text('STARLY FIT', style: AppTypography.hudDisplay)
                  .animate(delay: 200.ms)
                  .fadeIn(duration: 500.ms)
                  .shimmer(delay: 700.ms, duration: 1200.ms, color: AppColors.primary),
              SizedBox(height: 6.h),
              Text(
                'LEVEL UP YOUR CREW',
                style: AppTypography.hudLabel,
              ).animate(delay: 400.ms).fadeIn(),
              SizedBox(height: 28.h),
              SizedBox(width: 160.w, child: const SegmentedBar(progress: 1, segments: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
