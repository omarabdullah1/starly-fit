import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/avatar_stage.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/level_header.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../history/ui/screens/session_history_screen.dart';
import '../../data/models/body_metric.dart';
import '../../data/models/client.dart';
import '../../logic/client_detail_cubit.dart';
import '../../logic/client_detail_state.dart';
import '../widgets/metric_chart.dart';
import '../widgets/metric_history_tile.dart';
import '../widgets/pin_card.dart';

/// Crew view of a member: progress, InBody history, coach notes, PIN login.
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
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClientDetailCubit, ClientDetailState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) {
        showHudSnack(context, state.message!);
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
        return HudScaffold(
          title: client.name.split(' ').first,
          counter: 'LVL ${client.level}',
          actions: [
            IconButton(
              tooltip: 'Sessions history',
              onPressed: () => context.push(
                AppRoutes.memberHistoryPath(client.id),
                extra: MemberHistoryArgs(
                  name: client.name.split(' ').first,
                  ownTrainerId: client.trainerId,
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
              _Header(client: client).hudIn(0),
              SizedBox(height: 12.h),
              LevelHeader(
                level: client.level,
                xp: client.xpInLevel,
                xpMax: Client.xpPerLevel,
                sideLabel: 'Sessions',
                sideValue: '${client.sessionsCompleted}',
                sideIcon: Icons.sports_gymnastics_rounded,
              ).hudIn(1),
              SizedBox(height: 12.h),
              _QuickStats(client: client, metrics: state.metrics).hudIn(2),
              SizedBox(height: 12.h),
              PinCard(
                client: client,
                pin: state.pin,
                busy: state.pinBusy,
                onGenerate: cubit.generatePin,
                onReveal: cubit.revealPin,
                onHide: cubit.hidePin,
              ).hudIn(3),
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
}

class _Header extends StatelessWidget {
  const _Header({required this.client});

  final Client client;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190.h,
      child: Row(
        children: [
          SizedBox(
            width: 130.w,
            child: AvatarStage(gender: client.gender, height: 190.h, interactive: false),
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
                    HudBadge(
                      text: client.trainingType.label,
                      color: client.trainingType == TrainingType.group
                          ? AppColors.violet
                          : AppColors.primary,
                    ),
                    if (client.age != null)
                      HudBadge(text: '${client.age} yrs', color: AppColors.textSecondary),
                    HudBadge(text: client.gender.label, color: AppColors.textSecondary),
                  ],
                ),
                SizedBox(height: 10.h),
                Text('Coach: ${client.trainerName ?? '-'}', style: AppTypography.caption),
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
      ('App login', client.hasPin ? 'Active' : 'Not created'),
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
