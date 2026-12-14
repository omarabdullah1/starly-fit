import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/neon_button.dart';
import '../widgets/gym_logo.dart';

/// Entry: GYMICS hero branding + Member Login / Join via Coach QR / Crew Login.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HudBackground(
        rails: true,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  children: [
                SizedBox(height: 16.h),
                Row(
                  children: [
                    const GymLogo(size: 36),
                    SizedBox(width: 10.w),
                    const GymicsWordmark(fontSize: 20, showTagline: false, centered: false),
                  ],
                ).animate().fadeIn(duration: 400.ms),
                const Spacer(),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 28.h),
                  decoration: BoxDecoration(
                    gradient: AppColors.cardGradient,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                    boxShadow: const [BoxShadow(color: AppColors.glow, blurRadius: 28)],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GymLogo(size: 72),
                      SizedBox(height: 18.h),
                      const GymicsWordmark(fontSize: 38, showTagline: true),
                      SizedBox(height: 14.h),
                      Text(
                        'Training, subscriptions, targets and coaching — all in one system.',
                        textAlign: TextAlign.center,
                        style: AppTypography.subtitle,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 180.ms).scale(begin: const Offset(0.95, 0.95)),
                const Spacer(),
                HudCard(
                  highlighted: true,
                  onTap: () => context.push(AppRoutes.memberQrJoin),
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                  child: Row(
                    children: [
                      Container(
                        width: 42.r,
                        height: 42.r,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary, size: 22.r),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('NEW MEMBER? JOIN VIA QR', style: AppTypography.hudTitle),
                            Text(
                              'Scan your coach\'s QR code to register',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                    ],
                  ),
                ).animate().fadeIn(delay: 350.ms).slideY(begin: 0.25),
                SizedBox(height: 10.h),
                HudCard(
                  onTap: () => context.push(AppRoutes.coachQrJoin),
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  child: Row(
                    children: [
                      Container(
                        width: 40.r,
                        height: 40.r,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(color: AppColors.borderBright),
                        ),
                        child: Icon(Icons.badge_rounded, color: AppColors.primary, size: 20.r),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('NEW COACH? JOIN VIA QR', style: AppTypography.hudTitle),
                            Text(
                              'Scan your Manager\'s QR to apply',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                    ],
                  ),
                ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.25),
                SizedBox(height: 14.h),
                NeonButton(
                  label: 'Member Login',
                  icon: Icons.person_rounded,
                  onPressed: () => context.push(AppRoutes.memberLogin),
                ).animate().fadeIn(delay: 450.ms).slideY(begin: 0.35),
                SizedBox(height: 12.h),
                NeonButton(
                  label: 'Crew Login',
                  icon: Icons.badge_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.crewLogin),
                ).animate().fadeIn(delay: 550.ms).slideY(begin: 0.35),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    ),
    ),
    );
  }
}
