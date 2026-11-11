import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/diamond_button.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../data/models/branch.dart';
import '../../logic/team_cubit.dart';
import '../../logic/team_state.dart';

/// Director: branches with their manager and crew counts.
class BranchesScreen extends StatelessWidget {
  const BranchesScreen({super.key, this.embedded = false});

  /// Inside the crew shell (TeamCubit already provided).
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (embedded) return const _BranchesView(showTitle: true);
    return BlocProvider(
      create: (_) => getIt<TeamCubit>(param1: getIt<SessionStore>().requireUser),
      child: const HudScaffold(title: 'Branches', body: _BranchesView(showTitle: false)),
    );
  }
}

class _BranchesView extends StatelessWidget {
  const _BranchesView({required this.showTitle});

  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TeamCubit, TeamState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<TeamCubit>().clearMessage();
      },
      builder: (context, state) {
        return Stack(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 140.h),
              children: [
                if (showTitle)
                  Row(
                    children: [
                      Text('BRANCHES', style: AppTypography.hudHeadline),
                      SizedBox(width: 10.w),
                      HudCounter(text: '${state.branches.length}'),
                    ],
                  ),
                SizedBox(height: 10.h),
                if (state.branches.isEmpty)
                  EmptyState(
                    icon: Icons.store_mall_directory_outlined,
                    title: 'No branches yet',
                    message: 'Create your first branch, then add its manager.',
                    action: 'Add branch',
                    onAction: () => _edit(context, null),
                  )
                else
                  for (var i = 0; i < state.branches.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: _BranchTile(
                        branch: state.branches[i],
                        state: state,
                        onEdit: () => _edit(context, state.branches[i]),
                      ).hudIn(i),
                    ),
              ],
            ),
            Positioned(
              right: 28.w,
              bottom: showTitle ? 110.h : 32.h,
              child: DiamondButton(
                icon: Icons.add_business_rounded,
                tooltip: 'Add branch',
                onPressed: () => _edit(context, null),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _edit(BuildContext context, Branch? branch) async {
    final cubit = context.read<TeamCubit>();
    final name = TextEditingController(text: branch?.name);
    final address = TextEditingController(text: branch?.address);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20.w,
          20.h,
          20.w,
          MediaQuery.viewInsetsOf(context).bottom + 28.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(branch == null ? 'NEW BRANCH' : 'EDIT BRANCH', style: AppTypography.hudHeadline),
            SizedBox(height: 14.h),
            HudField(
              label: 'Name',
              child: TextField(controller: name, autofocus: true),
            ),
            HudField(
              label: 'Address',
              child: TextField(controller: address),
            ),
            NeonButton(label: 'Save', onPressed: () => Navigator.pop(context, true)),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await cubit.saveBranch(
        Branch(
          id: branch?.id ?? '',
          name: name.text.trim(),
          address: address.text.trim().isEmpty ? null : address.text.trim(),
          managerId: branch?.managerId,
          managerName: branch?.managerName,
        ),
      );
    }
    name.dispose();
    address.dispose();
  }
}

class _BranchTile extends StatelessWidget {
  const _BranchTile({required this.branch, required this.state, required this.onEdit});

  final Branch branch;
  final TeamState state;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final crew = state.crew.where((u) => u.branchId == branch.id);
    final trainers = crew.where((u) => u.role.isTrainer).length;
    final assistants = crew.where((u) => u.role.isAssistant).length;
    return HudCard(
      onTap: onEdit,
      child: Row(
        children: [
          Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: AppColors.primaryMuted),
            ),
            child: const Icon(Icons.store_mall_directory_rounded, color: AppColors.primary),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(branch.name.toUpperCase(), style: AppTypography.hudTitle),
                Text(
                  'Manager: ${branch.managerName ?? 'not assigned'}',
                  style: AppTypography.caption.copyWith(
                    color: branch.managerName == null ? AppColors.warning : AppColors.textSecondary,
                  ),
                ),
                Text('$trainers trainers · $assistants assistants', style: AppTypography.caption),
              ],
            ),
          ),
          const Icon(Icons.edit_rounded, color: AppColors.textSecondary, size: 18),
        ],
      ),
    );
  }
}
