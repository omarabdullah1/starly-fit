import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/hud_toggle.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../data/repositories/team_repository.dart';

/// Working days/hours, break split, cover trainers and extra days off.
class ScheduleSettingsScreen extends StatefulWidget {
  const ScheduleSettingsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<ScheduleSettingsScreen> createState() => _ScheduleSettingsScreenState();
}

class _ScheduleSettingsScreenState extends State<ScheduleSettingsScreen> {
  final _repo = getIt<TeamRepository>();
  AppUser? _user;
  List<AppUser> _trainers = const [];
  bool _saving = false;

  late Set<int> _days;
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
      _start = u.schedule.startHour;
      _end = u.schedule.endHour;
      _splits = u.breakSplits;
      _cover = {...u.coverTrainerIds};
      final today = DateX.dayKey(DateTime.now());
      _offDates = u.offDates.where((d) => d.compareTo(today) >= 0).toList()..sort();
    });
  }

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
        schedule: u.schedule.copyWith(
          days: (_days.toList()..sort()),
          startHour: _start,
          endHour: _end,
        ),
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

  @override
  Widget build(BuildContext context) {
    final u = _user;
    if (u == null) return const HudScaffold(title: 'Schedule', body: LoadingView());
    final perBreak = (u.breakMinutesPerDay / _splits).round();

    return HudScaffold(
      title: 'Schedule',
      counter: u.firstName,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
        children: [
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
          const SectionHeader(title: 'Working hours'),
          Row(
            children: [
              Expanded(
                child: _hourPicker('From', _start, (v) => setState(() => _start = v), 5, 20),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _hourPicker('To', _end, (v) => setState(() => _end = v), _start + 3, 24),
              ),
            ],
          ),
          Text(
            '${_end - _start} bookable hourly slots per day',
            style: AppTypography.caption.copyWith(color: AppColors.primary),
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
          NeonButton(label: 'Save', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
        ],
      ),
    );
  }

  Widget _hourPicker(String label, int value, ValueChanged<int> onChanged, int min, int max) {
    final items = [for (var h = min; h <= max; h++) h];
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
