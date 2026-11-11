import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../data/models/client.dart';

/// Member login PIN: generate (first time), reveal, copy, regenerate.
class PinCard extends StatelessWidget {
  const PinCard({
    super.key,
    required this.client,
    required this.pin,
    required this.busy,
    required this.onGenerate,
    required this.onReveal,
    required this.onHide,
  });

  final Client client;
  final String? pin;
  final bool busy;
  final VoidCallback onGenerate;
  final VoidCallback onReveal;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    if (!client.hasPin) {
      return HudNotice(
        icon: Icons.key_rounded,
        title: 'No app login yet',
        message: 'Generate a 6-digit PIN. The member logs in with phone ${client.phone} + PIN.',
        actions: Padding(
          padding: EdgeInsets.all(10.r),
          child: NeonButton(
            label: 'Generate PIN',
            icon: Icons.auto_awesome_rounded,
            height: 42.h,
            loading: busy,
            onPressed: onGenerate,
          ),
        ),
      );
    }

    final digits = (pin ?? '••••••').split('');
    return HudCard(
      highlighted: pin != null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.key_rounded, color: AppColors.primary, size: 18),
              SizedBox(width: 8.w),
              Text('LOGIN PIN', style: AppTypography.hudTitle),
              const Spacer(),
              if (busy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else ...[
                IconButton(
                  tooltip: pin == null ? 'Reveal' : 'Hide',
                  visualDensity: VisualDensity.compact,
                  onPressed: pin == null ? onReveal : onHide,
                  icon: Icon(
                    pin == null ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (pin != null)
                  IconButton(
                    tooltip: 'Copy',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: pin!));
                      showHudSnack(context, 'PIN copied');
                    },
                    icon: const Icon(Icons.copy_rounded, color: AppColors.textSecondary),
                  ),
              ],
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              for (var i = 0; i < digits.length; i++) ...[
                if (i > 0) SizedBox(width: 6.w),
                Expanded(
                  child:
                      Container(
                            height: 46.h,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(
                                color: pin != null ? AppColors.primary : AppColors.border,
                              ),
                            ),
                            child: Text(
                              digits[i],
                              style: AppTypography.number.copyWith(
                                fontSize: 22,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                          .animate(key: ValueKey('$pin$i'))
                          .fadeIn(delay: (50 * i).ms)
                          .flipH(begin: -0.5, end: 0, duration: 250.ms),
                ),
              ],
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Fixed until regenerated. Old PIN stops working.',
                  style: AppTypography.caption,
                ),
              ),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        final ok = await confirmHud(
                          context,
                          title: 'Regenerate PIN',
                          message: 'The current PIN will stop working immediately.',
                          confirm: 'Regenerate',
                        );
                        if (ok) onGenerate();
                      },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('REGENERATE'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
