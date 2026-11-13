import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/avatar_stage.dart';
import '../../../../core/widgets/hud_background.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../data/models/user_role.dart';
import '../widgets/gym_logo.dart';

/// Entry: alternating male / female avatar + crew vs member login.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  Gender _gender = Gender.male;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) {
        setState(() => _gender = _gender == Gender.male ? Gender.female : Gender.male);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HudBackground(
        rails: true,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              children: [
                SizedBox(height: 12.h),
                Row(
                  children: [
                    const GymLogo(size: 36),
                    SizedBox(width: 10.w),
                    Text('STARLY FIT', style: AppTypography.hudTitle),
                  ],
                ).animate().fadeIn(duration: 400.ms),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 700),
                    switchInCurve: Curves.easeOut,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.94, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Center(
                      key: ValueKey(_gender),
                      child: AvatarStage(gender: _gender, height: 0.42.sh, interactive: false),
                    ),
                  ),
                ),
                Text(
                  'LEVEL UP',
                  style: AppTypography.hudDisplay.copyWith(color: AppColors.primary),
                ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.3),
                Text(
                  'YOUR BODY',
                  style: AppTypography.hudDisplay,
                ).animate().fadeIn(delay: 320.ms).slideY(begin: 0.3),
                SizedBox(height: 10.h),
                Text(
                  'Sessions, progress and your coach — in one place.',
                  textAlign: TextAlign.center,
                  style: AppTypography.subtitle,
                ).animate().fadeIn(delay: 450.ms),
                SizedBox(height: 26.h),
                NeonButton(
                  label: 'Member Login',
                  icon: Icons.person_rounded,
                  onPressed: () => context.push(AppRoutes.memberLogin),
                ).animate().fadeIn(delay: 550.ms).slideY(begin: 0.4),
                SizedBox(height: 12.h),
                NeonButton(
                  label: 'Crew Login',
                  icon: Icons.badge_rounded,
                  variant: NeonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.crewLogin),
                ).animate().fadeIn(delay: 650.ms).slideY(begin: 0.4),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
