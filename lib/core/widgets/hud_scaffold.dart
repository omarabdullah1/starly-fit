import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'hud_background.dart';

/// Screen shell with the HUD background and an italic uppercase header
/// ("< LOCKER   7/30").
class HudScaffold extends StatelessWidget {
  const HudScaffold({
    super.key,
    required this.body,
    this.title,
    this.counter,
    this.actions = const [],
    this.showBack,
    this.floatingActionButton,
    this.bottomBar,
    this.rails = false,
  });

  final Widget body;
  final String? title;

  /// Small boxed counter next to the title (e.g. "2/2").
  final String? counter;
  final List<Widget> actions;

  /// Defaults to `true` when the route can pop.
  final bool? showBack;
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final bool rails;

  @override
  Widget build(BuildContext context) {
    final canPop = showBack ?? context.canPop();
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomBar,
      body: HudBackground(
        rails: rails,
        child: SafeArea(
          bottom: bottomBar == null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                HudHeader(title: title!, counter: counter, actions: actions, showBack: canPop),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class HudHeader extends StatelessWidget {
  const HudHeader({
    super.key,
    required this.title,
    this.counter,
    this.actions = const [],
    this.showBack = false,
  });

  final String title;
  final String? counter;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(showBack ? 4.w : 20.w, 8.h, 12.w, 8.h),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              color: AppColors.textPrimary,
            ),
          Flexible(
            child: Text(
              title.toUpperCase(),
              style: AppTypography.hudHeadline,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (counter != null) ...[SizedBox(width: 10.w), HudCounter(text: counter!)],
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

/// Small bordered counter box ("7/30").
class HudCounter extends StatelessWidget {
  const HudCounter({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5.r),
        border: Border.all(color: AppColors.borderBright),
        color: AppColors.surface,
      ),
      child: Text(text, style: AppTypography.caption.copyWith(fontSize: 11)),
    );
  }
}
