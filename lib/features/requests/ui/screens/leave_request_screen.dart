import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/request_policy.dart';
import '../../logic/requests_cubit.dart';

/// Leave request (optionally appointing a trainer as break approver while
/// the assistant is away).
class LeaveRequestScreen extends StatelessWidget {
  const LeaveRequestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<RequestsCubit>(param1: getIt<SessionStore>().requireUser),
      child: const _LeaveView(),
    );
  }
}

class _LeaveView extends StatefulWidget {
  const _LeaveView();

  @override
  State<_LeaveView> createState() => _LeaveViewState();
}

class _LeaveViewState extends State<_LeaveView> {
  final AppUser _me = getIt<SessionStore>().requireUser;
  final _reason = TextEditingController();
  DateTimeRange _range = DateTimeRange(
    start: DateX.today().add(const Duration(days: 1)),
    end: DateX.today().add(const Duration(days: 1)),
  );
  bool _appoint = false;
  AppUser? _approver;
  List<AppUser> _trainers = const [];
  bool _sending = false;

  bool get _canAppoint =>
      _me.role.isManager || (_me.role.isAssistant && _me.permissions.delegateBreakApprover);

  @override
  void initState() {
    super.initState();
    if (_canAppoint) {
      getIt<TeamRepository>().fetchCrew(branchId: _me.branchId).then((crew) {
        if (mounted) {
          setState(() => _trainers = crew.where((u) => u.role.isTrainer).toList());
        }
      });
    }
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_appoint && _approver == null) {
      showHudSnack(context, 'Choose the break approver', error: true);
      return;
    }
    setState(() => _sending = true);
    final ok = await context.read<RequestsCubit>().createLeave(
      fromDay: DateX.dayKey(_range.start),
      toDay: DateX.dayKey(_range.end),
      reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
      breakApprover: _appoint ? _approver : null,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    final msg = context.read<RequestsCubit>().state.message;
    showHudSnack(context, msg ?? (ok ? 'Sent' : 'Failed'), error: !ok);
    if (ok) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final approverRole = switch (RequestPolicy.leaveEntry(_me.role).key) {
      'pending_assistant' => 'Assistant → Manager',
      'pending_director' => 'Fitness Director',
      _ => 'Fitness Manager',
    };
    final days = _range.end.difference(_range.start).inDays + 1;

    return HudScaffold(
      title: 'Request Leave',
      body: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
        children: [
          HudNotice(
            icon: Icons.route_rounded,
            title: 'Approval chain',
            message: 'Goes to: $approverRole',
          ),
          SizedBox(height: 16.h),
          HudField(
            label: 'Dates · $days day(s)',
            child: OutlinedButton.icon(
              onPressed: () async {
                final r = await showDateRangePicker(
                  context: context,
                  firstDate: DateX.today(),
                  lastDate: DateX.today().add(const Duration(days: 365)),
                  initialDateRange: _range,
                );
                if (r != null) setState(() => _range = r);
              },
              icon: const Icon(Icons.date_range_rounded),
              label: Text(
                days == 1
                    ? DateX.pretty(_range.start)
                    : '${DateX.short(_range.start)} → ${DateX.short(_range.end)}',
              ),
            ),
          ),
          HudField(
            label: 'Reason',
            child: TextField(controller: _reason, maxLines: 3),
          ),
          if (_canAppoint) ...[
            SwitchListTile(
              value: _appoint,
              onChanged: (v) => setState(() => _appoint = v),
              contentPadding: EdgeInsets.zero,
              title: Text('Appoint a break approver', style: AppTypography.label),
              subtitle: Text(
                'A trainer approves other trainers\' breaks during your leave.',
                style: AppTypography.caption,
              ),
            ),
            if (_appoint)
              DropdownButtonFormField<String>(
                initialValue: _approver?.uid,
                dropdownColor: AppColors.surfaceHigh,
                hint: Text(_trainers.isEmpty ? 'Loading…' : 'Choose trainer'),
                items: [
                  for (final t in _trainers) DropdownMenuItem(value: t.uid, child: Text(t.name)),
                ],
                onChanged: (id) =>
                    setState(() => _approver = _trainers.firstWhere((t) => t.uid == id)),
              ),
          ] else if (_me.role.isAssistant)
            Text(
              'Appointing a break approver needs manager permission.',
              style: AppTypography.caption,
            ),
          SizedBox(height: 24.h),
          NeonButton(
            label: 'Send request',
            icon: Icons.send_rounded,
            loading: _sending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
