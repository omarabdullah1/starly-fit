import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../../team/data/models/branch.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/branch_target.dart';
import '../../data/repositories/targets_repository.dart';

/// Monthly Target Allocation & Trainer Tracking Board:
/// - Director sets branch total target.
/// - Fitness Manager & Assistant split/distribute target across trainers.
/// - Manager views every trainer's target, achieved revenue, all their members,
///   and sends direct comments to trainers.
class TargetBoardScreen extends StatefulWidget {
  const TargetBoardScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<TargetBoardScreen> createState() => _TargetBoardScreenState();
}

class _TargetBoardScreenState extends State<TargetBoardScreen> {
  final _targetsRepo = getIt<TargetsRepository>();
  final _teamRepo = getIt<TeamRepository>();
  final _clientsRepo = getIt<ClientsRepository>();
  late final AppUser _viewer = getIt<SessionStore>().requireUser;

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _selectedBranchId;
  List<Branch> _branches = const [];

  @override
  void initState() {
    super.initState();
    _selectedBranchId = _viewer.branchId;
    if (_viewer.role.isDirector) _loadBranches();
  }

  Future<void> _loadBranches() async {
    final list = await _teamRepo.fetchBranches();
    if (!mounted) return;
    setState(() {
      _branches = list;
      _selectedBranchId ??= list.firstOrNull?.id;
    });
  }

  void _shiftMonth(int delta) => setState(() {
    _month = DateTime(_month.year, _month.month + delta);
  });

  String get _monthLabel {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${names[_month.month - 1]} ${_month.year}';
  }

  @override
  Widget build(BuildContext context) {
    final branchId = _selectedBranchId ?? _viewer.branchId ?? '';
    final branchName =
        _branches.where((b) => b.id == branchId).firstOrNull?.name ?? 'My Branch';

    final body = ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
      children: [
        if (widget.embedded)
          Text('TARGET BOARD', style: AppTypography.hudHeadline),
        SizedBox(height: 8.h),
        Row(
          children: [
            IconButton(
              onPressed: () => _shiftMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primary),
            ),
            Expanded(
              child: Center(
                child: Text(
                  _monthLabel.toUpperCase(),
                  style: AppTypography.hudTitle.copyWith(color: AppColors.primary),
                ),
              ),
            ),
            IconButton(
              onPressed: () => _shiftMonth(1),
              icon: const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
            ),
          ],
        ),
        if (_viewer.role.isDirector && _branches.isNotEmpty) ...[
          SizedBox(height: 8.h),
          DropdownButtonFormField<String>(
            initialValue: branchId.isEmpty ? null : branchId,
            dropdownColor: AppColors.surfaceHigh,
            decoration: const InputDecoration(labelText: 'Branch'),
            items: [
              for (final b in _branches) DropdownMenuItem(value: b.id, child: Text(b.name)),
            ],
            onChanged: (id) => setState(() => _selectedBranchId = id),
          ),
          SizedBox(height: 12.h),
        ],
        if (branchId.isEmpty)
          const EmptyState(icon: Icons.store_mall_directory_rounded, title: 'Select a branch')
        else
          StreamBuilder<BranchTarget?>(
            stream: _targetsRepo.watchBranchTarget(branchId, _month.year, _month.month),
            builder: (context, targetSnap) {
              final target = targetSnap.data;
              return StreamBuilder<List<AppUser>>(
                stream: _teamRepo.watchBranchCrew(branchId),
                builder: (context, crewSnap) {
                  final crew = crewSnap.data ?? const [];
                  final staff =
                      crew
                          .where((u) => u.role.isTrainer || u.role.isAssistant)
                          .toList()
                        ..sort(
                          (a, b) => a.role == b.role
                              ? a.name.compareTo(b.name)
                              : (a.role.isAssistant ? -1 : 1),
                        );
                  return StreamBuilder<List<Client>>(
                    stream: _clientsRepo.watchBranchClients(branchId),
                    builder: (context, clientsSnap) {
                      final clients = clientsSnap.data ?? const [];
                      return _BoardContent(
                        viewer: _viewer,
                        branch: Branch(id: branchId, name: branchName),
                        year: _month.year,
                        month: _month.month,
                        target: target,
                        trainers: staff,
                        clients: clients,
                        onSetBranchTarget: () =>
                            _openDirectorTargetDialog(Branch(id: branchId, name: branchName), target),
                        onDistribute: () => _openDistributeSheet(
                          Branch(id: branchId, name: branchName),
                          target,
                          staff,
                        ),
                        onConfirmDistribution: (approve) =>
                            _confirmPendingDistribution(target!, approve: approve),
                        onCommentTrainer: (t) => _openCommentSheet(t),
                      );
                    },
                  );
                },
              );
            },
          ),
      ],
    );

    if (widget.embedded) return body;
    return HudScaffold(title: 'Target Board', body: body);
  }

  Future<void> _openDirectorTargetDialog(Branch branch, BranchTarget? current) async {
    final ctrl = TextEditingController(
      text: current != null && current.totalTarget > 0
          ? current.totalTarget.toStringAsFixed(0)
          : '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('SET ${branch.name.toUpperCase()} TARGET', style: AppTypography.hudTitle),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Target amount (EGP)', suffixText: 'EGP'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SAVE')),
        ],
      ),
    );
    final val = double.tryParse(ctrl.text.trim());
    ctrl.dispose();
    if (ok == true && val != null && val >= 0) {
      final r = await _targetsRepo.setBranchTarget(
        branch: branch,
        year: _month.year,
        month: _month.month,
        totalTarget: val,
        actor: _viewer,
      );
      if (mounted) {
        r.when(
          success: (_) => showHudSnack(context, 'Branch target updated'),
          failure: (e) => showHudSnack(context, e, error: true),
        );
      }
    }
  }

  Future<void> _openDistributeSheet(
    Branch branch,
    BranchTarget? current,
    List<AppUser> trainers,
  ) async {
    if (_viewer.role.isAssistant && !_viewer.permissions.distributeTargets) {
      showHudSnack(
        context,
        'Ask your Fitness Manager for target distribution permission.',
        error: true,
      );
      return;
    }
    if (trainers.isEmpty) {
      showHudSnack(context, 'No trainers or assistants in this branch.', error: true);
      return;
    }
    final isAssistantProposal = _viewer.role.isAssistant;
    final ctrls = {
      for (final t in trainers)
        t.uid: TextEditingController(
          text: ((isAssistantProposal && (current?.hasPendingDistribution ?? false)
                      ? current!.pendingTargetFor(t.uid)
                      : current?.targetFor(t.uid)) ??
                  0) >
              0
              ? (isAssistantProposal && (current?.hasPendingDistribution ?? false)
                      ? current!.pendingTargetFor(t.uid)
                      : current!.targetFor(t.uid))
                  .toStringAsFixed(0)
              : '',
        ),
    };
    final branchGoal = current?.totalTarget ?? 0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final sum = ctrls.values.fold<double>(
            0,
            (acc, c) => acc + (double.tryParse(c.text.trim()) ?? 0),
          );
          final over = branchGoal > 0 && sum > branchGoal + 0.01;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20.w,
              20.h,
              20.w,
              28.h + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAssistantProposal ? 'PROPOSE TARGET DISTRIBUTION' : 'DISTRIBUTE TARGET',
                    style: AppTypography.hudHeadline,
                  ),
                  if (isAssistantProposal)
                    Padding(
                      padding: EdgeInsets.only(top: 4.h, bottom: 4.h),
                      child: Text(
                        'Your Fitness Manager will confirm before it goes live.',
                        style: AppTypography.caption.copyWith(color: AppColors.warning),
                      ),
                    ),
                  Text(
                    branchGoal > 0
                        ? 'Branch Goal: ${branchGoal.toStringAsFixed(0)} EGP · Assigned: ${sum.toStringAsFixed(0)} EGP'
                        : 'Assigned Total: ${sum.toStringAsFixed(0)} EGP (Director has not set a cap yet)',
                    style: AppTypography.caption.copyWith(
                      color: over ? AppColors.danger : AppColors.primary,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  for (final t in trainers)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.name, style: AppTypography.bodyMedium),
                                Text(
                                  t.role.label,
                                  style: AppTypography.caption.copyWith(
                                    fontSize: 10,
                                    color: t.role.isAssistant
                                        ? AppColors.info
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 12.w),
                          SizedBox(
                            width: 130.w,
                            child: TextField(
                              controller: ctrls[t.uid],
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setSheet(() {}),
                              decoration: const InputDecoration(
                                hintText: '0',
                                suffixText: 'EGP',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(height: 12.h),
                  NeonButton(
                    label: isAssistantProposal ? 'Submit for Manager Confirmation' : 'Save Distribution',
                    icon: Icons.check_rounded,
                    onPressed: over
                        ? null
                        : () async {
                            final map = <String, double>{
                              for (final t in trainers)
                                t.uid: double.tryParse(ctrls[t.uid]!.text.trim()) ?? 0,
                            };
                            final names = {for (final t in trainers) t.uid: t.name};
                            final r = await _targetsRepo.distributeTrainerTargets(
                              branchId: branch.id,
                              branchName: branch.name,
                              year: _month.year,
                              month: _month.month,
                              trainerTargets: map,
                              trainerNames: names,
                              actor: _viewer,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              r.when(
                                success: (_) => showHudSnack(
                                  context,
                                  isAssistantProposal
                                      ? 'Distribution sent to Fitness Manager for confirmation'
                                      : 'Targets distributed',
                                ),
                                failure: (e) => showHudSnack(context, e, error: true),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    for (final c in ctrls.values) {
      c.dispose();
    }
  }

  Future<void> _confirmPendingDistribution(
    BranchTarget target, {
    required bool approve,
  }) async {
    String? note;
    if (!approve) {
      final ctrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('DECLINE DISTRIBUTION', style: AppTypography.hudTitle),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(hintText: 'Reason / feedback (optional)'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('DECLINE'),
            ),
          ],
        ),
      );
      note = ctrl.text.trim();
      ctrl.dispose();
      if (ok != true) return;
    } else {
      final ok = await confirmHud(
        context,
        title: 'Confirm Target Distribution',
        message:
            'Apply target distribution of ${target.pendingDistributedTotal.toStringAsFixed(0)} EGP submitted by ${target.pendingByName ?? 'Assistant'}?',
        confirm: 'Confirm',
      );
      if (!ok) return;
    }

    final r = await _targetsRepo.confirmPendingDistribution(
      target: target,
      manager: _viewer,
      approve: approve,
      note: note,
    );
    if (!mounted) return;
    r.when(
      success: (_) => showHudSnack(
        context,
        approve ? 'Target distribution confirmed!' : 'Distribution declined',
      ),
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  Future<void> _openCommentSheet(AppUser trainer) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('COMMENT TO ${trainer.firstName.toUpperCase()}', style: AppTypography.hudTitle),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Write feedback or target coaching note...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SEND')),
        ],
      ),
    );
    final text = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && text.isNotEmpty) {
      final r = await _targetsRepo.addTrainerComment(
        trainer: trainer,
        author: _viewer,
        text: text,
      );
      if (mounted) {
        r.when(
          success: (_) => showHudSnack(context, 'Comment sent to ${trainer.firstName}'),
          failure: (e) => showHudSnack(context, e, error: true),
        );
      }
    }
  }
}

class _BoardContent extends StatelessWidget {
  const _BoardContent({
    required this.viewer,
    required this.branch,
    required this.year,
    required this.month,
    required this.target,
    required this.trainers,
    required this.clients,
    required this.onSetBranchTarget,
    required this.onDistribute,
    required this.onConfirmDistribution,
    required this.onCommentTrainer,
  });

  final AppUser viewer;
  final Branch branch;
  final int year;
  final int month;
  final BranchTarget? target;
  final List<AppUser> trainers;
  final List<Client> clients;
  final VoidCallback onSetBranchTarget;
  final VoidCallback onDistribute;
  final ValueChanged<bool> onConfirmDistribution;
  final ValueChanged<AppUser> onCommentTrainer;

  @override
  Widget build(BuildContext context) {
    final total = target?.totalTarget ?? 0;
    final distributed = target?.distributedTotal ?? 0;
    final achieved = target?.achievedTotal ?? 0;
    final remaining = target?.remainingBranchTarget ?? 0;
    final pct = total > 0 ? (achieved / total).clamp(0.0, 1.0) : 0.0;
    final canDistribute =
        viewer.role.isManager ||
        viewer.role.isDirector ||
        (viewer.role.isAssistant && viewer.permissions.distributeTargets);
    final hasPending = target?.hasPendingDistribution ?? false;
    final myAssigned = target?.targetFor(viewer.uid) ?? 0;
    final myAchieved = target?.achievedFor(viewer.uid) ?? 0;
    final myRemaining = target?.remainingFor(viewer.uid) ?? 0;
    final myPct = myAssigned > 0 ? (myAchieved / myAssigned).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewer.role.isAssistant) ...[
          HudCard(
            highlighted: true,
            accent: AppColors.info,
            onTap: () => context.push(AppRoutes.trainerTargetPath(viewer.uid)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'MY ASSISTANT TARGET',
                        style: AppTypography.hudLabel.copyWith(color: AppColors.info),
                      ),
                    ),
                    Text(
                      '${(myPct * 100).toStringAsFixed(0)}%',
                      style: AppTypography.number.copyWith(fontSize: 18, color: AppColors.info),
                    ),
                    SizedBox(width: 6.w),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.info),
                  ],
                ),
                SizedBox(height: 6.h),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5.r),
                  child: LinearProgressIndicator(
                    value: myPct,
                    minHeight: 7.h,
                    backgroundColor: AppColors.surfaceHigh,
                    color: myPct >= 1 ? AppColors.success : AppColors.info,
                  ),
                ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    _miniStat('My Goal', '${myAssigned.toStringAsFixed(0)} EGP'),
                    _miniStat('Achieved', '${myAchieved.toStringAsFixed(0)} EGP', AppColors.success),
                    _miniStat('Left', '${myRemaining.toStringAsFixed(0)} EGP', AppColors.warning),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (hasPending && target != null) ...[
          HudCard(
            highlighted: true,
            accent: AppColors.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.pending_actions_rounded, color: AppColors.warning),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        'PENDING DISTRIBUTION BY ${(target!.pendingByName ?? 'ASSISTANT').toUpperCase()}',
                        style: AppTypography.hudLabel.copyWith(color: AppColors.warning),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  'Proposed total: ${target!.pendingDistributedTotal.toStringAsFixed(0)} EGP'
                  ' · ${viewer.role.isAssistant ? 'Waiting for Manager confirmation' : 'Review & confirm below'}',
                  style: AppTypography.caption,
                ),
                SizedBox(height: 8.h),
                for (final t in trainers)
                  if (target!.pendingTargetFor(t.uid) > 0 || target!.targetFor(t.uid) > 0)
                    Padding(
                      padding: EdgeInsets.only(bottom: 4.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${t.name} (${t.role.isAssistant ? 'Assistant' : 'Coach'})',
                              style: AppTypography.caption,
                            ),
                          ),
                          Text(
                            '${target!.targetFor(t.uid).toStringAsFixed(0)} → '
                            '${target!.pendingTargetFor(t.uid).toStringAsFixed(0)} EGP',
                            style: AppTypography.label.copyWith(
                              fontSize: 12,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                if (viewer.role.isManager || viewer.role.isDirector) ...[
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: NeonButton(
                          label: 'Decline',
                          icon: Icons.close_rounded,
                          variant: NeonVariant.danger,
                          height: 38.h,
                          onPressed: () => onConfirmDistribution(false),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: NeonButton(
                          label: 'Confirm',
                          icon: Icons.check_rounded,
                          height: 38.h,
                          onPressed: () => onConfirmDistribution(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 12.h),
        ],
        if (target?.distributionStatus == 'rejected' &&
            target?.distributionNote != null &&
            viewer.role.isAssistant) ...[
          HudNotice(
            icon: Icons.info_outline_rounded,
            color: AppColors.danger,
            title: 'Last distribution proposal declined',
            message: 'Manager note: ${target!.distributionNote}',
          ),
          SizedBox(height: 12.h),
        ],
        HudCard(
          highlighted: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${branch.name.toUpperCase()} TARGET',
                      style: AppTypography.hudTitle,
                    ),
                  ),
                  Text(
                    '${(pct * 100).toStringAsFixed(0)}%',
                    style: AppTypography.number.copyWith(fontSize: 20, color: AppColors.primary),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8.h,
                  backgroundColor: AppColors.surfaceHigh,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  _miniStat('Branch Goal', '${total.toStringAsFixed(0)} EGP'),
                  _miniStat('Distributed', '${distributed.toStringAsFixed(0)} EGP'),
                  _miniStat('Achieved', '${achieved.toStringAsFixed(0)} EGP', AppColors.success),
                  _miniStat('Remaining', '${remaining.toStringAsFixed(0)} EGP', AppColors.warning),
                ],
              ),
              SizedBox(height: 12.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  if (viewer.role.isDirector)
                    NeonButton(
                      label: 'Set Branch Target',
                      icon: Icons.flag_rounded,
                      expand: false,
                      height: 38.h,
                      onPressed: onSetBranchTarget,
                    ),
                  if (canDistribute)
                    NeonButton(
                      label: viewer.role.isAssistant
                          ? 'Propose Distribution'
                          : 'Distribute Targets',
                      icon: Icons.pie_chart_rounded,
                      variant: viewer.role.isDirector ? NeonVariant.ghost : NeonVariant.primary,
                      expand: false,
                      height: 38.h,
                      onPressed: onDistribute,
                    ),
                ],
              ),
              if (viewer.role.isAssistant && !viewer.permissions.distributeTargets)
                Padding(
                  padding: EdgeInsets.only(top: 6.h),
                  child: Text(
                    'Ask your Fitness Manager for target distribution permission to distribute.',
                    style: AppTypography.caption,
                  ),
                ),
            ],
          ),
        ),
        SectionHeader(title: 'Coaches & Assistants', trailing: '${trainers.length}'),
        if (trainers.isEmpty)
          const EmptyState(icon: Icons.sports_rounded, title: 'No coaches or assistants in this branch')
        else
          for (final t in trainers)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: _TrainerTargetCard(
                trainer: t,
                assigned: target?.targetFor(t.uid) ?? 0,
                achieved: target?.achievedFor(t.uid) ?? 0,
                members: clients.where((c) => c.allTrainerIds.contains(t.uid)).toList(),
                canComment: viewer.role.isManager || viewer.role.isDirector,
                onComment: () => onCommentTrainer(t),
              ),
            ),
        SectionHeader(
          title: 'Monthly Activity Log',
          trailing: '${target?.events.length ?? 0}',
        ),
        if (target == null || target!.events.isEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: Text(
              'No target actions or revenue recorded in this month yet.',
              style: AppTypography.caption,
            ),
          )
        else
          for (final ev in target!.events)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: HudCard(
                padding: EdgeInsets.all(11.r),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      switch (ev.action) {
                        'branch_target' => Icons.flag_rounded,
                        'confirmed_distribution' || 'distributed' => Icons.pie_chart_rounded,
                        'proposed_distribution' => Icons.pending_actions_rounded,
                        'declined_distribution' => Icons.cancel_outlined,
                        _ => Icons.payments_rounded,
                      },
                      size: 18.r,
                      color: ev.action == 'declined_distribution'
                          ? AppColors.danger
                          : ev.action == 'proposed_distribution'
                          ? AppColors.warning
                          : AppColors.primary,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ev.summary, style: AppTypography.bodyMedium.copyWith(fontSize: 13)),
                          SizedBox(height: 2.h),
                          Text(
                            '${ev.actorName} (${ev.actorRole}) · ${DateX.short(ev.at)} ${DateX.time(ev.at)}',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    if (ev.amount != null && ev.amount! > 0)
                      HudBadge(
                        text: '${ev.amount!.toStringAsFixed(0)} EGP',
                        color: ev.action == 'revenue' ? AppColors.success : AppColors.primary,
                      ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _miniStat(String label, String val, [Color color = AppColors.textPrimary]) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption.copyWith(fontSize: 10)),
        Text(
          val,
          style: AppTypography.label.copyWith(fontSize: 12, color: color),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class _TrainerTargetCard extends StatefulWidget {
  const _TrainerTargetCard({
    required this.trainer,
    required this.assigned,
    required this.achieved,
    required this.members,
    required this.canComment,
    required this.onComment,
  });

  final AppUser trainer;
  final double assigned;
  final double achieved;
  final List<Client> members;
  final bool canComment;
  final VoidCallback onComment;

  @override
  State<_TrainerTargetCard> createState() => _TrainerTargetCardState();
}

class _TrainerTargetCardState extends State<_TrainerTargetCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rem = (widget.assigned - widget.achieved).clamp(0.0, double.infinity);
    final pct = widget.assigned > 0 ? (widget.achieved / widget.assigned).clamp(0.0, 1.0) : 0.0;

    return HudCard(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(
                initials: widget.trainer.initials,
                gender: widget.trainer.gender,
                online: widget.trainer.active,
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.trainer.name,
                            style: AppTypography.title.copyWith(fontSize: 15),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        HudBadge(
                          text: widget.trainer.role.isAssistant ? 'Assistant' : 'Coach',
                          color: widget.trainer.role.isAssistant
                              ? AppColors.info
                              : AppColors.primary,
                        ),
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Target: ${widget.assigned.toStringAsFixed(0)} · '
                      'Done: ${widget.achieved.toStringAsFixed(0)} · '
                      'Left: ${rem.toStringAsFixed(0)} EGP',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6.h,
              backgroundColor: AppColors.surfaceHigh,
              color: pct >= 1 ? AppColors.success : AppColors.primary,
            ),
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              Text(
                '${widget.members.length} MEMBERS',
                style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
              ),
              Icon(
                _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: AppColors.textSecondary,
                size: 18,
              ),
              const Spacer(),
              if (widget.canComment)
                IconButton(
                  tooltip: 'Send comment',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.all(4.r),
                  constraints: const BoxConstraints(),
                  onPressed: widget.onComment,
                  icon: const Icon(Icons.comment_rounded, color: AppColors.primary, size: 19),
                ),
              SizedBox(width: 8.w),
              IconButton(
                tooltip: 'Full Target Details',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.all(4.r),
                constraints: const BoxConstraints(),
                onPressed: () => context.push(AppRoutes.trainerTargetPath(widget.trainer.uid)),
                icon: const Icon(Icons.analytics_rounded, color: AppColors.primary, size: 20),
              ),
              SizedBox(width: 8.w),
              IconButton(
                tooltip: 'Coach Profile',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.all(4.r),
                constraints: const BoxConstraints(),
                onPressed: () => context.push(AppRoutes.crewDetails(widget.trainer.uid)),
                icon: const Icon(Icons.open_in_new_rounded, color: AppColors.textSecondary, size: 18),
              ),
            ],
          ),
          if (_expanded) ...[
            const Divider(),
            if (widget.members.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Text('No assigned members yet.', style: AppTypography.caption),
              )
            else
              for (final m in widget.members)
                Builder(
                  builder: (context) {
                    final plan = m.planFor(widget.trainer.uid);
                    final type = plan?.trainingType ?? m.trainingType;
                    final isGroup = type == TrainingType.group;
                    final status = plan?.subscriptionStatus ?? m.subscriptionStatus;
                    final pkg = plan?.packageSessions ?? m.packageSessions;
                    final rem = plan?.remainingSessions ?? m.remainingSessions;
                    final paid = plan?.paidAmount ?? m.paidAmount;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Flexible(child: Text(m.name, style: AppTypography.bodyMedium)),
                          SizedBox(width: 6.w),
                          HudBadge(
                            text: type.short,
                            color: isGroup ? AppColors.violet : AppColors.primary,
                          ),
                          if (m.hasTransferRequest) ...[
                            SizedBox(width: 6.w),
                            const HudBadge(text: 'Transfer Req', color: AppColors.warning),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        '${status.label} · '
                        '${pkg > 0 ? '$rem/$pkg left' : 'No plan'}'
                        '${paid > 0 ? ' · ${paid.toStringAsFixed(0)} EGP' : ''}',
                        style: AppTypography.caption,
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
                      onTap: () => context.push(AppRoutes.clientDetails(m.id)),
                    );
                  },
                ),
          ],
        ],
      ),
    );
  }
}
