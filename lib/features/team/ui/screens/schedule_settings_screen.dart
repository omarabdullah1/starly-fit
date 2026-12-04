import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../data/repositories/team_repository.dart';

/// Working days/shifts (Morning 6-15, Evening 1 11-20, Evening 2 15-24),
/// break split, cover trainers and schedule change requests.
class ScheduleSettingsScreen extends StatefulWidget {
  const ScheduleSettingsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<ScheduleSettingsScreen> createState() => _ScheduleSettingsScreenState();
}

class _ScheduleSettingsScreenState extends State<ScheduleSettingsScreen> {
  final _repo = getIt<TeamRepository>();
  late final AppUser _viewer = getIt<SessionStore>().requireUser;
  AppUser? _user;
  List<AppUser> _trainers = const [];
  bool _saving = false;

  late Set<int> _days;
  late ShiftType _shift;
  late int _start;
  late int _end;
  late int _splits;
  late Set<String> _cover;
  late List<String> _offDates;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await _repo.getUser(widget.uid);
    if (u == null || !mounted) return;
    final crew = await _repo.fetchCrew(branchId: u.branchId);
    if (!mounted) return;
    setState(() {
      _user = u;
      _trainers = crew.where((c) => c.role.isTrainer && c.uid != u.uid).toList();
      _days = {...u.schedule.days};
      _shift = u.schedule.shiftType;
      _start = u.schedule.startHour.clamp(_shift.minHour, _shift.maxHour - 1);
      _end = u.schedule.endHour.clamp(_start + 1, _shift.maxHour);
      _splits = u.breakSplits;
      _cover = {...u.coverTrainerIds};
      final today = DateX.dayKey(DateTime.now());
      _offDates = u.offDates.where((d) => d.compareTo(today) >= 0).toList()..sort();
    });
  }

  void _selectShift(ShiftType s) {
    setState(() {
      _shift = s;
      _start = s.minHour;
      _end = s.maxHour;
    });
  }

  WorkSchedule get _draftSchedule => WorkSchedule(
    days: _days.toList()..sort(),
    shiftType: _shift,
    startHour: _start,
    endHour: _end,
  );

  Future<void> _save() async {
    final u = _user!;
    if (_days.isEmpty) {
      showHudSnack(context, 'Pick at least one working day', error: true);
      return;
    }
    if (_end - _start < 3) {
      showHudSnack(context, 'A shift needs at least 3 hours', error: true);
      return;
    }
    setState(() => _saving = true);
    final today = DateX.dayKey(DateTime.now());
    final pastOff = u.offDates.where((d) => d.compareTo(today) < 0);
    final r = await _repo.updateUser(
      u.copyWith(
        schedule: _draftSchedule,
        breakSplits: _splits,
        coverTrainerIds: _cover.toList(),
        offDates: [...pastOff, ..._offDates],
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    r.when(
      success: (_) {
        showHudSnack(context, 'Schedule saved');
        context.pop();
      },
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  Future<void> _requestChange() async {
    if (_days.isEmpty) {
      showHudSnack(context, 'Pick at least one working day', error: true);
      return;
    }
    if (_end - _start < 3) {
      showHudSnack(context, 'A shift needs at least 3 hours', error: true);
      return;
    }
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('REQUEST SCHEDULE CHANGE', style: AppTypography.hudTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_shift.label} · ${DateX.hourLabel(_start)} – ${DateX.hourLabel(_end)}',
              style: AppTypography.label.copyWith(color: AppColors.primary),
            ),
            SizedBox(height: 10.h),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Reason for shift / hours change...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SEND REQUEST')),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (ok != true) return;
    if (reason.isEmpty) {
      if (mounted) showHudSnack(context, 'Reason is required.', error: true);
      return;
    }

    setState(() => _saving = true);
    final r = await getIt<RequestsRepository>().createScheduleChangeRequest(
      trainer: _user!,
      requested: _draftSchedule,
      reason: reason,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    r.when(
      success: (_) {
        showHudSnack(context, 'Schedule change request sent for approval');
        context.pop();
      },
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) return const HudScaffold(title: 'Schedule', body: LoadingView());
    final perBreak = (u.breakMinutesPerDay / _splits).round();
    final isSelfTrainer = _viewer.role.isTrainer && _viewer.uid == u.uid;

    return HudScaffold(
      title: 'Schedule & Shifts',
      counter: u.firstName,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
        children: [
          const SectionHeader(title: 'Shift Window'),
          for (final s in ShiftType.values)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: HudCard(
                highlighted: _shift == s,
                onTap: () => _selectShift(s),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                child: Row(
                  children: [
                    Icon(
                      s == ShiftType.morning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                      color: _shift == s ? AppColors.primary : AppColors.textSecondary,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.label, style: AppTypography.title.copyWith(fontSize: 15)),
                          Text('Range: ${s.rangeLabel}', style: AppTypography.caption),
                        ],
                      ),
                    ),
                    Icon(
                      _shift == s
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: _shift == s ? AppColors.primary : AppColors.textHint,
                    ),
                  ],
                ),
              ),
            ),
          const SectionHeader(title: 'Hours Inside Shift Range'),
          Row(
            children: [
              Expanded(
                child: _hourPicker(
                  'From',
                  _start,
                  (v) => setState(() {
                    _start = v;
                    if (_end <= _start) _end = (_start + 3).clamp(_start + 1, _shift.maxHour);
                  }),
                  _shift.minHour,
                  _shift.maxHour - 3,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _hourPicker(
                  'To',
                  _end,
                  (v) => setState(() => _end = v),
                  (_start + 3).clamp(_shift.minHour, _shift.maxHour),
                  _shift.maxHour,
                ),
              ),
            ],
          ),
          Text(
            '${_end - _start} bookable hourly slots per day (${_shift.label})',
            style: AppTypography.caption.copyWith(color: AppColors.primary),
          ),
          const SectionHeader(title: 'Working days'),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final d in DateX.weekdayNames.entries)
                _DayChip(
                  label: d.value,
                  selected: _days.contains(d.key),
                  onTap: () => setState(
                    () => _days.contains(d.key) ? _days.remove(d.key) : _days.add(d.key),
                  ),
                ),
            ],
          ),
          if (u.role.isTrainer) ...[
            const SectionHeader(title: 'Daily break (60 min)'),
            HudToggle(
              options: const ['3 breaks', '4 breaks'],
              selected: _splits == 3 ? 0 : 1,
              onChanged: (i) => setState(() => _splits = i == 0 ? 3 : 4),
            ),
            SizedBox(height: 6.h),
            Text(
              '$_splits × $perBreak min · never in the first or last hour',
              style: AppTypography.caption,
            ),
            SectionHeader(title: 'Cover trainers', trailing: '${_cover.length}'),
            Text('Who can take your members on your days off.', style: AppTypography.caption),
            SizedBox(height: 8.h),
            if (_trainers.isEmpty)
              Text('No other trainers in this branch.', style: AppTypography.caption)
            else
              HudCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final t in _trainers)
                      CheckboxListTile(
                        value: _cover.contains(t.uid),
                        onChanged: (v) =>
                            setState(() => v == true ? _cover.add(t.uid) : _cover.remove(t.uid)),
                        activeColor: AppColors.primary,
                        checkColor: AppColors.onPrimary,
                        title: Text(t.name, style: AppTypography.bodyMedium),
                        subtitle: Text(
                          t.schedule.days.map((d) => DateX.weekdayNames[d]).join(' '),
                          style: AppTypography.caption,
                        ),
                      ),
                  ],
                ),
              ),
          ],
          SectionHeader(title: 'Extra days off', trailing: '${_offDates.length}'),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final d in _offDates)
                InputChip(
                  label: Text(DateX.short(DateX.parseDay(d))),
                  backgroundColor: AppColors.surfaceHigh,
                  side: const BorderSide(color: AppColors.border),
                  onDeleted: () => setState(() => _offDates.remove(d)),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
                label: const Text('Add day'),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.primaryMuted),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    firstDate: DateX.today(),
                    lastDate: DateX.today().add(const Duration(days: 365)),
                    initialDate: DateX.today(),
                  );
                  if (d == null) return;
                  final key = DateX.dayKey(d);
                  if (!_offDates.contains(key)) {
                    setState(() => _offDates = [..._offDates, key]..sort());
                  }
                },
              ),
            ],
          ),
          SizedBox(height: 28.h),
          if (isSelfTrainer) ...[
            NeonButton(
              label: 'Request Schedule Change',
              icon: Icons.send_rounded,
              loading: _saving,
              onPressed: _requestChange,
            ),
            SizedBox(height: 10.h),
            NeonButton(
              label: 'Save Cover & Breaks',
              icon: Icons.save_rounded,
              variant: NeonVariant.ghost,
              loading: _saving,
              onPressed: _save,
            ),
          ] else
            NeonButton(label: 'Save', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
        ],
      ),
    );
  }

  Widget _hourPicker(String label, int value, ValueChanged<int> onChanged, int min, int max) {
    final safeMax = max < min ? min : max;
    final items = [for (var h = min; h <= safeMax; h++) h];
    final v = items.contains(value) ? value : items.first;
    if (v != value) WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(v));
    return HudField(
      label: label,
      child: DropdownButtonFormField<int>(
        initialValue: v,
        dropdownColor: AppColors.surfaceHigh,
        items: [
          for (final h in items)
            DropdownMenuItem(
              value: h,
              child: Text(h == 24 ? '12 AM (midnight)' : DateX.hourLabel(h)),
            ),
        ],
        onChanged: (h) {
          if (h != null) onChanged(h);
        },
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 44.w,
        height: 44.w,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : null,
          color: selected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: selected ? Colors.transparent : AppColors.border),
          boxShadow: selected ? const [BoxShadow(color: AppColors.glow, blurRadius: 10)] : null,
        ),
        child: Text(
          label.toUpperCase(),
          style: AppTypography.hudLabel.copyWith(
            color: selected ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
