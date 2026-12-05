import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/qr_payload.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/level_header.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../../core/widgets/qr_scanner_sheet.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../history/ui/screens/session_history_screen.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/body_metric.dart';
import '../../data/models/client.dart';
import '../../data/models/subscription_package.dart';
import '../../logic/client_detail_cubit.dart';
import '../../logic/client_detail_state.dart';
import '../widgets/metric_chart.dart';
import '../widgets/metric_history_tile.dart';

/// Crew view of a member: subscription activation, QR pass, check-in, transfer,
/// InBody history and coach notes.
class ClientDetailScreen extends StatelessWidget {
  const ClientDetailScreen({super.key, required this.clientId});

  final String clientId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ClientDetailCubit>(param1: clientId),
      child: const _DetailView(),
    );
  }
}

class _DetailView extends StatefulWidget {
  const _DetailView();

  @override
  State<_DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<_DetailView> {
  int _tab = 0;
  String? _selectedCoachId;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = getIt<SessionStore>().requireUser;
    return BlocConsumer<ClientDetailCubit, ClientDetailState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!, error: state.messageIsError);
        context.read<ClientDetailCubit>().clearMessage();
      },
      builder: (context, state) {
        final client = state.client;
        final cubit = context.read<ClientDetailCubit>();
        if (client == null) {
          return HudScaffold(
            title: 'Member',
            body: state.status == ViewStatus.failure
                ? ErrorView(message: state.error ?? 'Not found')
                : const LoadingView(),
          );
        }
        final plans = client.allPlans;
        final defaultTid = client.trainerId.isNotEmpty
            ? client.trainerId
            : (client.allTrainerIds.firstOrNull ?? '');
        final targetTid = me.role.isTrainer
            ? me.uid
            : (_selectedCoachId != null &&
                      plans.any((p) => p.trainerId == _selectedCoachId)
                  ? _selectedCoachId!
                  : defaultTid);
        final activePlan = targetTid.isNotEmpty ? client.planFor(targetTid) : null;
        return HudScaffold(
          title: client.name.split(' ').first,
          counter: 'LVL ${client.level}',
          actions: [
            IconButton(
              tooltip: 'Member QR',
              onPressed: () => showQrDialog(
                context,
                title: '${client.name} QR',
                subtitle: 'Scan this QR to check in or manage subscription.',
                qrWidget: QrImageView(
                  data: QrPayload.memberPass(client.id),
                  size: 200,
                ),
              ),
              icon: const Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
            ),
            IconButton(
              tooltip: 'Sessions history',
              onPressed: () => context.push(
                AppRoutes.memberHistoryPath(client.id),
                extra: MemberHistoryArgs(
                  name: client.name.split(' ').first,
                  ownTrainerId: targetTid.isNotEmpty ? targetTid : client.trainerId,
                ),
              ),
              icon: const Icon(Icons.history_rounded, color: AppColors.primary),
            ),
            IconButton(
              tooltip: 'Edit member',
              onPressed: () => context.push(AppRoutes.clientEditPath(client.id), extra: client),
              icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
            ),
          ],
          body: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 40.h),
            children: [
              if (client.hasTransferRequest) ...[
                HudNotice(
                  icon: Icons.swap_horiz_rounded,
                  color: AppColors.warning,
                  title: 'Transfer Request Pending',
                  message: client.pendingTransferReason?.isNotEmpty == true
                      ? 'Reason: ${client.pendingTransferReason}'
                      : 'Awaiting transfer approval in Requests.',
                ),
                SizedBox(height: 12.h),
              ],
              _Header(client: client, activePlan: activePlan, isTrainerViewer: me.role.isTrainer)
                  .hudIn(0),
              if (!me.role.isTrainer && plans.length > 1) ...[
                SizedBox(height: 6.h),
                HudChipBar(
                  padding: EdgeInsets.zero,
                  options: [
                    for (final p in plans)
                      '${(p.trainerName ?? 'Coach').split(' ').first} (${p.trainingType.short})',
                  ],
                  selected: plans
                      .indexWhere((p) => p.trainerId == targetTid)
                      .clamp(0, plans.length - 1),
                  onChanged: (i) =>
                      setState(() => _selectedCoachId = plans[i].trainerId),
                ),
              ],
              SizedBox(height: 12.h),
              _SubscriptionCard(
                client: client,
                plan: activePlan,
                me: me,
                busy: state.actionBusy,
                onActivate: () => _openActivationSheet(context, cubit, client, me, targetTid),
                onCheckIn: () => cubit.checkInSession(
                  me,
                  trainerId: targetTid.isNotEmpty ? targetTid : null,
                ),
                onTransfer: () => _openTransferSheet(context, client, me, targetTid),
              ).hudIn(1),
              SizedBox(height: 12.h),
              LevelHeader(
                level: client.level,
                xp: client.xpInLevel,
                xpMax: Client.xpPerLevel,
                sideLabel: 'Sessions',
                sideValue: '${client.sessionsCompleted}',
                sideIcon: Icons.sports_gymnastics_rounded,
              ).hudIn(2),
              SizedBox(height: 12.h),
              _QuickStats(client: client, metrics: state.metrics).hudIn(3),
              SizedBox(height: 16.h),
              HudToggle(
                options: const ['Progress', 'Notes', 'Info'],
                selected: _tab,
                onChanged: (i) => setState(() => _tab = i),
              ),
              SizedBox(height: 12.h),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: switch (_tab) {
                  0 => _ProgressTab(key: const ValueKey(0), client: client, metrics: state.metrics),
                  1 => _NotesTab(key: const ValueKey(1), state: state, controller: _note),
                  _ => _InfoTab(key: const ValueKey(2), client: client),
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openActivationSheet(
    BuildContext context,
    ClientDetailCubit cubit,
    Client client,
    AppUser me,
    String targetTrainerId,
  ) async {
    final cfg = await getIt<TargetsRepository>().fetchAppConfig();
    if (!context.mounted) return;
    final plan = targetTrainerId.isNotEmpty ? client.planFor(targetTrainerId) : null;
    int sessions = (plan?.packageSessions ?? client.packageSessions) > 0
        ? (plan?.packageSessions ?? client.packageSessions)
        : 8;
    TrainingType type = plan?.trainingType ?? client.trainingType;
    int discount = 0;
    PaymentMethod method = PaymentMethod.cash;
    final can15 = me.discount15Unlocked || me.role.isDirector;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final price = cfg.priceFor(sessions, type);
          final finalPrice = GymAppConfig.discounted(price, discount);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20.w,
              20.h,
              20.w,
              28.h + MediaQuery.of(sheetCtx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ACTIVATE / ASSIGN PLAN', style: AppTypography.hudHeadline),
                  SizedBox(height: 10.h),
                  Text('PACKAGE (SESSIONS)', style: AppTypography.hudLabel),
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      for (final c in kPackageSessions)
                        ChoiceChip(
                          label: Text('$c Sessions'),
                          selected: sessions == c,
                          onSelected: (_) => setSheet(() => sessions = c),
                        ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  HudToggle(
                    options: const ['One to One', 'Group'],
                    selected: type == TrainingType.oneToOne ? 0 : 1,
                    onChanged: (i) =>
                        setSheet(() => type = i == 0 ? TrainingType.oneToOne : TrainingType.group),
                  ),
                  SizedBox(height: 12.h),
                  Text('DISCOUNT TIER', style: AppTypography.hudLabel),
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      for (final d in kDiscountTiers)
                        ChoiceChip(
                          label: Text(
                            d == 15 && !can15 ? '15% (Locked)' : '$d%',
                          ),
                          selected: discount == d,
                          onSelected: (_) async {
                            if (d == 15 && !can15) {
                              final ok = await confirmHud(
                                sheetCtx,
                                title: 'Request 15% Unlock',
                                message: '15% discount requires Director approval. Send request?',
                                confirm: 'Send Request',
                              );
                              if (ok && sheetCtx.mounted) {
                                final res = await getIt<RequestsRepository>()
                                    .createDiscountUnlockRequest(trainer: me, client: client);
                                if (sheetCtx.mounted) {
                                  res.when(
                                    success: (_) =>
                                        showHudSnack(sheetCtx, '15% request sent to Director'),
                                    failure: (e) => showHudSnack(sheetCtx, e, error: true),
                                  );
                                }
                              }
                              return;
                            }
                            setSheet(() => discount = d);
                          },
                        ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Text('PAYMENT METHOD', style: AppTypography.hudLabel),
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 8.w,
                    children: [
                      for (final m in PaymentMethod.values)
                        ChoiceChip(
                          label: Text(m.isAvailable ? m.label : '${m.label} (Unavailable)'),
                          selected: method == m,
                          onSelected: m.isAvailable ? (_) => setSheet(() => method = m) : null,
                        ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  HudCard(
                    highlighted: true,
                    child: Row(
                      children: [
                        Text('TOTAL DUE', style: AppTypography.hudLabel),
                        const Spacer(),
                        Text(
                          '${finalPrice.toStringAsFixed(0)} EGP',
                          style: AppTypography.number.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  NeonButton(
                    label: 'Activate Subscription',
                    icon: Icons.verified_rounded,
                    onPressed: () async {
                      Navigator.pop(sheetCtx);
                      await cubit.activateSubscription(
                        actor: me,
                        packageSessions: sessions,
                        trainingType: type,
                        packagePrice: price,
                        discountPct: discount,
                        paymentMethod: method,
                        trainerId: targetTrainerId.isNotEmpty ? targetTrainerId : null,
                        trainerName: me.role.isTrainer
                            ? me.name
                            : (plan?.trainerName ?? client.trainerName),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openTransferSheet(
    BuildContext context,
    Client client,
    AppUser me,
    String fromTrainerId,
  ) async {
    final sourceId = fromTrainerId.isNotEmpty ? fromTrainerId : client.trainerId;
    final crew = await getIt<TeamRepository>().fetchCrew(branchId: client.branchId);
    final trainers = crew.where((u) => u.role.isTrainer && u.uid != sourceId).toList();
    final fromTrainer = crew.where((u) => u.uid == sourceId).firstOrNull;
    if (!context.mounted) return;
    if (trainers.isEmpty || fromTrainer == null) {
      showHudSnack(context, 'No other trainers in this branch.', error: true);
      return;
    }

    AppUser selectedTrainer = trainers.first;
    bool permanent = true;
    DateTime from = DateX.today();
    DateTime to = DateX.today().add(const Duration(days: 7));
    final reasonCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20.w,
            20.h,
            20.w,
            28.h + MediaQuery.of(sheetCtx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TRANSFER MEMBER', style: AppTypography.hudHeadline),
                Text(
                  '${client.name} · ${client.remainingSessions} remaining sessions',
                  style: AppTypography.caption,
                ),
                SizedBox(height: 12.h),
                HudField(
                  label: 'To Coach',
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedTrainer.uid,
                    dropdownColor: AppColors.surfaceHigh,
                    items: [
                      for (final t in trainers) DropdownMenuItem(value: t.uid, child: Text(t.name)),
                    ],
                    onChanged: (id) => setSheet(
                      () => selectedTrainer = trainers.firstWhere((t) => t.uid == id),
                    ),
                  ),
                ),
                HudToggle(
                  options: const ['Permanent', 'Temporary / Dated'],
                  selected: permanent ? 0 : 1,
                  onChanged: (i) => setSheet(() => permanent = i == 0),
                ),
                if (!permanent) ...[
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: sheetCtx,
                              firstDate: DateX.today(),
                              lastDate: DateX.today().add(const Duration(days: 365)),
                              initialDate: from,
                            );
                            if (d != null) setSheet(() => from = d);
                          },
                          child: Text('From: ${DateX.short(from)}'),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final d = await showDatePicker(
                              context: sheetCtx,
                              firstDate: from,
                              lastDate: DateX.today().add(const Duration(days: 365)),
                              initialDate: to.isBefore(from) ? from : to,
                            );
                            if (d != null) setSheet(() => to = d);
                          },
                          child: Text('To: ${DateX.short(to)}'),
                        ),
                      ),
                    ],
                  ),
                ],
                SizedBox(height: 12.h),
                HudField(
                  label: 'Transfer Reason (Required)',
                  child: TextField(
                    controller: reasonCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'Why is this member being transferred?'),
                  ),
                ),
                NeonButton(
                  label: 'Submit Transfer Request',
                  icon: Icons.swap_horiz_rounded,
                  onPressed: () async {
                    if (reasonCtrl.text.trim().isEmpty) {
                      showHudSnack(sheetCtx, 'Please write transfer reasons.', error: true);
                      return;
                    }
                    final res = await getIt<RequestsRepository>().createClientTransferRequest(
                      client: client,
                      fromTrainer: fromTrainer,
                      toTrainer: selectedTrainer,
                      actor: me,
                      permanent: permanent,
                      fromDay: permanent ? null : DateX.dayKey(from),
                      toDay: permanent ? null : DateX.dayKey(to),
                      reason: reasonCtrl.text.trim(),
                    );
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    if (context.mounted) {
                      res.when(
                        success: (_) => showHudSnack(context, 'Transfer request submitted'),
                        failure: (e) => showHudSnack(context, e, error: true),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    reasonCtrl.dispose();
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.client,
    this.plan,
    required this.me,
    required this.busy,
    required this.onActivate,
    required this.onCheckIn,
    required this.onTransfer,
  });

  final Client client;
  final CoachSubscription? plan;
  final AppUser me;
  final bool busy;
  final VoidCallback onActivate;
  final VoidCallback onCheckIn;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final status = plan?.subscriptionStatus ?? client.subscriptionStatus;
    final pkgSessions = plan?.packageSessions ?? client.packageSessions;
    final remSessions = plan?.remainingSessions ?? client.remainingSessions;
    final paid = plan?.paidAmount ?? client.paidAmount;
    final disc = plan?.discountPct ?? client.discountPct;
    final payMethod = plan?.paymentMethod ?? client.paymentMethod;
    final pending = status.isPending;
    final active = status.isActive;
    final color = pending
        ? AppColors.info
        : active
        ? AppColors.success
        : AppColors.danger;
    return HudCard(
      highlighted: pending,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.card_membership_rounded, color: color),
              SizedBox(width: 8.w),
              Expanded(child: Text('SUBSCRIPTION', style: AppTypography.hudTitle)),
              HudBadge(text: status.label, color: color),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pkgSessions > 0
                          ? '$remSessions / $pkgSessions sessions left'
                          : 'No active package assigned yet',
                      style: AppTypography.title,
                    ),
                    if (paid > 0)
                      Text(
                        'Paid: ${paid.toStringAsFixed(0)} EGP'
                        '${disc > 0 ? ' (-$disc%)' : ''}'
                        '${payMethod != null ? ' · ${payMethod.toUpperCase()}' : ''}',
                        style: AppTypography.caption,
                      ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          if (busy)
            const LoadingView()
          else
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                NeonButton(
                  label: pending ? 'Activate Account' : 'Assign / Renew Plan',
                  icon: Icons.verified_rounded,
                  expand: false,
                  height: 40.h,
                  onPressed: onActivate,
                ),
                if (active && (pkgSessions == 0 || remSessions > 0))
                  NeonButton(
                    label: 'Check-in Session',
                    icon: Icons.check_circle_outline_rounded,
                    variant: NeonVariant.ghost,
                    expand: false,
                    height: 40.h,
                    onPressed: onCheckIn,
                  ),
                if (me.role.isCrew && !client.hasTransferRequest)
                  NeonButton(
                    label: 'Transfer',
                    icon: Icons.swap_horiz_rounded,
                    variant: NeonVariant.ghost,
                    expand: false,
                    height: 40.h,
                    onPressed: onTransfer,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.client,
    this.activePlan,
    this.isTrainerViewer = false,
  });

  final Client client;
  final CoachSubscription? activePlan;
  final bool isTrainerViewer;

  @override
  Widget build(BuildContext context) {
    final plans = client.allPlans;
    final coachLabel = isTrainerViewer && activePlan != null
        ? activePlan!.trainerName ?? client.trainerName ?? '-'
        : plans.length > 1
        ? plans.map((p) => p.trainerName ?? p.trainerId).join(', ')
        : (activePlan?.trainerName ?? client.trainerName ?? '-');
    final displayType = activePlan?.trainingType ?? client.trainingType;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          SizedBox(
            width: 110.w,
            child: Center(child: GymicsCrest(initials: client.initials, size: 92.r)),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(client.name.toUpperCase(), style: AppTypography.hudTitle),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    if (isTrainerViewer || plans.length <= 1)
                      HudBadge(
                        text: displayType.label,
                        color: displayType == TrainingType.group
                            ? AppColors.violet
                            : AppColors.primary,
                      )
                    else
                      for (final p in plans)
                        HudBadge(
                          text: '${p.trainerName?.split(' ').first ?? 'Coach'}: ${p.trainingType.short}',
                          color: p.trainingType == TrainingType.group
                              ? AppColors.violet
                              : AppColors.primary,
                        ),
                    if (client.age != null)
                      HudBadge(text: '${client.age} yrs', color: AppColors.textSecondary),
                    HudBadge(text: client.gender.label, color: AppColors.textSecondary),
                  ],
                ),
                SizedBox(height: 10.h),
                Text(
                  plans.length > 1 && !isTrainerViewer
                      ? 'Coaches: $coachLabel'
                      : 'Coach: $coachLabel',
                  style: AppTypography.caption,
                ),
                Text('Phone: ${client.phone}', style: AppTypography.caption),
                if (client.goal != null)
                  Text(
                    'Goal: ${client.goal}',
                    style: AppTypography.caption.copyWith(color: AppColors.primary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStats extends StatelessWidget {
  const _QuickStats({required this.client, required this.metrics});

  final Client client;
  final List<BodyMetric> metrics;

  double? _delta(double? Function(BodyMetric) read) {
    final asc = [...metrics]..sort((a, b) => a.date.compareTo(b.date));
    final v = asc.map(read).whereType<double>().toList();
    if (v.length < 2) return null;
    return v.last - v.first;
  }

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8.h,
      crossAxisSpacing: 8.w,
      childAspectRatio: 1.75,
      children: [
        StatTile(
          label: 'Weight',
          value: BodyMath.fmt(client.weightKg),
          unit: 'kg',
          icon: Icons.monitor_weight_outlined,
          delta: _delta((m) => m.weightKg),
          deltaGoodWhenNegative: true,
        ),
        StatTile(
          label: 'BMI · ${BodyMath.bmiCategory(client.bmi)}',
          value: BodyMath.fmt(client.bmi),
          icon: Icons.speed_rounded,
          delta: _delta((m) => m.bmi),
          deltaGoodWhenNegative: true,
        ),
        StatTile(
          label: 'Body fat',
          value: BodyMath.fmt(client.bodyFatPct),
          unit: '%',
          icon: Icons.water_drop_outlined,
          color: AppColors.warning,
          delta: _delta((m) => m.bodyFatPct),
          deltaGoodWhenNegative: true,
        ),
        StatTile(
          label: 'Muscle mass',
          value: BodyMath.fmt(client.muscleMassKg),
          unit: 'kg',
          icon: Icons.fitness_center_rounded,
          color: AppColors.success,
          delta: _delta((m) => m.muscleMassKg),
        ),
      ],
    );
  }
}

class _ProgressTab extends StatelessWidget {
  const _ProgressTab({super.key, required this.client, required this.metrics});

  final Client client;
  final List<BodyMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientDetailCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MetricChartCard(metrics: metrics),
        SizedBox(height: 12.h),
        NeonButton(
          label: 'Add InBody entry',
          icon: Icons.add_chart_rounded,
          variant: NeonVariant.ghost,
          onPressed: () => context.push(AppRoutes.clientMetricPath(client.id), extra: client),
        ),
        SectionHeader(title: 'History', trailing: '${metrics.length}'),
        if (metrics.isEmpty)
          Text('No entries yet.', style: AppTypography.caption)
        else
          for (var i = 0; i < metrics.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: MetricHistoryTile(
                metric: metrics[i],
                onEdit: () =>
                    context.push(AppRoutes.clientMetricPath(client.id), extra: metrics[i]),
                onDelete: () async {
                  final ok = await confirmHud(
                    context,
                    title: 'Delete entry',
                    message: 'Remove the entry of ${DateX.pretty(metrics[i].date)}?',
                    confirm: 'Delete',
                    danger: true,
                  );
                  if (ok) cubit.deleteMetric(metrics[i].id);
                },
              ).hudIn(i),
            ),
      ],
    );
  }
}

class _NotesTab extends StatelessWidget {
  const _NotesTab({super.key, required this.state, required this.controller});

  final ClientDetailState state;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientDetailCubit>();
    final me = getIt<SessionStore>().requireUser;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          maxLines: 3,
          minLines: 1,
          decoration: InputDecoration(
            hintText: 'Write a coach note…',
            suffixIcon: IconButton(
              icon: const Icon(Icons.send_rounded, color: AppColors.primary),
              onPressed: () {
                cubit.addNote(controller.text, me);
                controller.clear();
                FocusScope.of(context).unfocus();
              },
            ),
          ),
        ),
        SizedBox(height: 12.h),
        if (state.notes.isEmpty)
          const EmptyState(
            icon: Icons.sticky_note_2_outlined,
            title: 'No notes yet',
            message: 'Add notes from here or from a session card.',
          )
        else
          for (var i = 0; i < state.notes.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: HudCard(
                accent: state.notes[i].sessionId != null ? AppColors.primary : AppColors.violet,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.notes[i].sessionLabel ?? DateX.pretty(state.notes[i].createdAt),
                            style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                          ),
                        ),
                        if (state.notes[i].authorId == me.uid)
                          InkWell(
                            onTap: () => cubit.deleteNote(state.notes[i].id),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: AppColors.textHint,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 6.h),
                    Text(state.notes[i].text, style: AppTypography.bodyMedium),
                    SizedBox(height: 6.h),
                    Text(
                      '${state.notes[i].authorName} · ${DateX.short(state.notes[i].createdAt)} ${DateX.time(state.notes[i].createdAt)}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ).hudIn(i),
            ),
      ],
    );
  }
}

class _InfoTab extends StatelessWidget {
  const _InfoTab({super.key, required this.client});

  final Client client;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Phone', client.phone),
      ('Age', client.age?.toString() ?? '-'),
      ('Gender', client.gender.label),
      ('Height', BodyMath.fmt(client.heightCm, unit: 'cm')),
      ('Training', client.trainingType.label),
      ('Coach', client.trainerName ?? '-'),
      ('Goal', client.goal ?? '-'),
      ('Medical', client.medicalNotes ?? '-'),
      ('Check-ins', '${client.metricsCount}'),
      ('Member since', client.createdAt == null ? '-' : DateX.pretty(client.createdAt!)),
      ('App login', client.hasAccount ? 'Active (Password)' : 'Not created'),
    ];
    return HudCard(
      child: Column(
        children: [
          for (final r in rows)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 7.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110.w,
                    child: Text(r.$1, style: AppTypography.caption),
                  ),
                  Expanded(child: Text(r.$2, style: AppTypography.bodyMedium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
