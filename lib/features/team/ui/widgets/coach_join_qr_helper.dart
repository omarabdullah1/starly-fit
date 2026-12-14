import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../auth/data/models/app_user.dart';
import '../../data/models/branch.dart';
import '../../data/repositories/team_repository.dart';

/// Displays the Manager / Director's Branch Coach Join QR code.
/// For Directors when no branch is pre-selected, prompts to pick a branch first.
Future<void> showCoachJoinQrDialog(
  BuildContext context, {
  required AppUser viewer,
  List<Branch>? branches,
  String? selectedBranchId,
}) async {
  String? branchId = selectedBranchId ?? viewer.branchId;
  String? branchName;

  final branchList =
      branches ?? (viewer.role.isDirector ? await getIt<TeamRepository>().fetchBranches() : const []);
  if (!context.mounted) return;

  if (branchId == null || branchId.isEmpty) {
    if (branchList.isEmpty) {
      showHudSnack(context, 'Create a branch first.', error: true);
      return;
    }
    if (branchList.length == 1) {
      branchId = branchList.first.id;
      branchName = branchList.first.name;
    } else {
      final picked = await showModalBottomSheet<Branch>(
        context: context,
        builder: (ctx) => Padding(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SELECT BRANCH FOR COACH QR', style: AppTypography.hudHeadline),
              SizedBox(height: 10.h),
              for (final b in branchList)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: HudCard(
                    onTap: () => Navigator.pop(ctx, b),
                    padding: EdgeInsets.all(12.r),
                    child: Row(
                      children: [
                        const Icon(Icons.store_mall_directory_rounded, color: AppColors.primary),
                        SizedBox(width: 10.w),
                        Expanded(child: Text(b.name, style: AppTypography.title)),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      if (picked == null || !context.mounted) return;
      branchId = picked.id;
      branchName = picked.name;
    }
  } else {
    branchName = branchList.where((b) => b.id == branchId).firstOrNull?.name;
  }

  final payload = QrPayload.crewJoin(
    branchId: branchId,
    inviterId: viewer.uid,
    branchName: branchName,
    inviterName: viewer.name,
  );
  await showQrDialog(
    context,
    title: 'Coach Join QR',
    subtitle:
        'New coaches scan this code to apply to ${branchName ?? 'this branch'}. '
        'You will review & approve them in Requests.',
    copyValue: payload,
    qrWidget: QrImageView(data: payload, size: 200),
  );
}
