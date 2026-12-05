import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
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
                  final trainers = crew.where((u) => u.role.isTrainer).toList();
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
                        trainers: trainers,
                        clients: clients,
                        onSetBranchTarget: () =>
                            _openDirectorTargetDialog(Branch(id: branchId, name: branchName), target),
                        onDistribute: () => _openDistributeSheet(
                          Branch(id: branchId, name: branchName),
                          target,
                          trainers,
                        ),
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
    if (trainers.isEmpty) {
      showHudSnack(context, 'No trainers in this branch to assign targets.', error: true);
      return;
    }
    final ctrls = {
      for (final t in trainers)
        t.uid: TextEditingController(
          text: (current?.targetFor(t.uid) ?? 0) > 0
              ? current!.targetFor(t.uid).toStringAsFixed(0)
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
                  Text('DISTRIBUTE TARGET', style: AppTypography.hudHeadline),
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
                          Expanded(child: Text(t.name, style: AppTypography.bodyMedium)),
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
                    label: 'Save Distribution',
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
                                success: (_) => showHudSnack(context, 'Targets distributed'),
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
  final ValueChanged<AppUser> onCommentTrainer;

  @override
  Widget build(BuildContext context) {
    final total = target?.totalTarget ?? 0;
    final distributed = target?.distributedTotal ?? 0;
    final achieved = target?.achievedTotal ?? 0;
    final remaining = target?.remainingBranchTarget ?? 0;
    final pct = total > 0 ? (achieved / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  if (viewer.role.isManager || viewer.role.isAssistant || viewer.role.isDirector)
                    NeonButton(
                      label: 'Distribute to Trainers',
                      icon: Icons.pie_chart_rounded,
                      variant: viewer.role.isDirector ? NeonVariant.ghost : NeonVariant.primary,
                      expand: false,
                      height: 38.h,
                      onPressed: onDistribute,
                    ),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(title: 'Trainers & Members', trailing: '${trainers.length}'),
        if (trainers.isEmpty)
          const EmptyState(icon: Icons.sports_rounded, title: 'No trainers in this branch')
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
                    Text(widget.trainer.name, style: AppTypography.title.copyWith(fontSize: 15)),
                    Text(
                      'Target: ${widget.assigned.toStringAsFixed(0)} · '
                      'Done: ${widget.achieved.toStringAsFixed(0)} · '
                      'Left: ${rem.toStringAsFixed(0)} EGP',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
              if (widget.canComment)
                IconButton(
                  tooltip: 'Send comment',
                  onPressed: widget.onComment,
                  icon: const Icon(Icons.comment_rounded, color: AppColors.primary),
                ),
              IconButton(
                tooltip: 'Full Target Details',
                onPressed: () => context.push(AppRoutes.trainerTargetPath(widget.trainer.uid)),
                icon: const Icon(Icons.analytics_rounded, color: AppColors.primary, size: 20),
              ),
              IconButton(
                tooltip: 'Coach Profile',
                onPressed: () => context.push(AppRoutes.crewDetails(widget.trainer.uid)),
                icon: const Icon(Icons.open_in_new_rounded, color: AppColors.textSecondary, size: 18),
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
              const Spacer(),
              Icon(
                _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: AppColors.textSecondary,
                size: 18,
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
