import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:printing/printing.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../breaks/data/repositories/breaks_repository.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../../team/data/models/branch.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../../data/models/report_data.dart';
import '../../data/services/pdf_report_builder.dart';
import '../../data/services/report_data_service.dart';

/// PT Director & Manager PDF Reports screen with month, branch, coach & section filters.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late final AppUser _viewer = getIt<SessionStore>().requireUser;
  late final ReportDataService _service = ReportDataService(
    team: getIt<TeamRepository>(),
    clients: getIt<ClientsRepository>(),
    booking: getIt<BookingRepository>(),
    breaks: getIt<BreaksRepository>(),
  );

  late DirectorReportFilter _filter = DirectorReportFilter(
    year: DateTime.now().year,
    month: DateTime.now().month,
    branchId: _viewer.role.isDirector ? null : _viewer.branchId,
  );

  List<Branch> _branches = const [];
  List<AppUser> _coaches = const [];
  DirectorReportData? _data;
  bool _loading = true;
  bool _exporting = false;
  String? _error;

  static const _monthNames = [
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

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  Future<void> _initAndLoad() async {
    final teamRepo = getIt<TeamRepository>();
    final branches = _viewer.role.isDirector ? await teamRepo.fetchBranches() : const <Branch>[];
    final crew = await teamRepo.fetchCrew(branchId: _filter.branchId);
    if (!mounted) return;
    setState(() {
      _branches = branches;
      _coaches = crew.where((u) => !u.role.isDirector).toList();
    });
    await _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.build(filter: _filter, actor: _viewer);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_filter.year, _filter.month + delta);
    setState(() {
      _filter = _filter.copyWith(year: next.year, month: next.month);
    });
    _loadReport();
  }

  Future<void> _onBranchChanged(String? branchId) async {
    final crew = await getIt<TeamRepository>().fetchCrew(branchId: branchId);
    if (!mounted) return;
    setState(() {
      _coaches = crew.where((u) => !u.role.isDirector).toList();
      _filter = _filter.copyWith(
        branchId: branchId,
        clearBranch: branchId == null,
        clearTrainer: true,
      );
    });
    await _loadReport();
  }

  void _toggleSection(ReportSection section) {
    final next = Set<ReportSection>.from(_filter.sections);
    if (next.contains(section)) {
      if (next.length == 1) return;
      next.remove(section);
    } else {
      next.add(section);
    }
    setState(() => _filter = _filter.copyWith(sections: next));
  }

  Future<void> _exportPdf({required bool preview}) async {
    final data = _data;
    if (data == null) return;
    setState(() => _exporting = true);
    try {
      final filteredData = DirectorReportData(
        filter: _filter,
        scopeLabel: data.scopeLabel,
        generatedAt: DateTime.now(),
        generatedBy: data.generatedBy,
        branches: data.branches,
        coaches: data.coaches,
      );
      final bytes = await PdfReportBuilder.build(filteredData);
      if (preview) {
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else {
        final m = _filter.month.toString().padLeft(2, '0');
        await Printing.sharePdf(
          bytes: bytes,
          filename: 'gymics_report_${_filter.year}_$m.pdf',
        );
      }
    } catch (e) {
      if (mounted) showHudSnack(context, 'Failed to generate PDF: $e', error: true);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = '${_monthNames[_filter.month - 1]} ${_filter.year}';
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final body = ListView(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 120.h),
      children: [
        if (widget.embedded) ...[
          Text('PDF REPORTS', style: AppTypography.hudHeadline),
          SizedBox(height: 8.h),
        ],
        Row(
          children: [
            IconButton(
              onPressed: () => _shiftMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded, color: AppColors.primary),
            ),
            Expanded(
              child: Center(
                child: Text(
                  monthLabel.toUpperCase(),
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
        SizedBox(height: 8.h),
        if (_viewer.role.isDirector && _branches.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: DropdownButtonFormField<String?>(
              initialValue: _filter.branchId,
              dropdownColor: AppColors.surfaceHigh,
              decoration: const InputDecoration(labelText: 'Branch'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('All Branches')),
                for (final b in _branches)
                  DropdownMenuItem<String?>(value: b.id, child: Text(b.name)),
              ],
              onChanged: _onBranchChanged,
            ),
          ),
        if (_coaches.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: DropdownButtonFormField<String?>(
              initialValue: _filter.trainerId,
              dropdownColor: AppColors.surfaceHigh,
              decoration: const InputDecoration(labelText: 'Coach'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('All Coaches')),
                for (final c in _coaches)
                  DropdownMenuItem<String?>(value: c.uid, child: Text(c.name)),
              ],
              onChanged: (v) {
                setState(() {
                  _filter = _filter.copyWith(
                    trainerId: v,
                    clearTrainer: v == null,
                  );
                });
                _loadReport();
              },
            ),
          ),
        const SectionHeader(title: 'Report Sections'),
        Wrap(
          spacing: 8.w,
          runSpacing: 6.h,
          children: [
            for (final s in ReportSection.values)
              FilterChip(
                label: Text(s.label),
                selected: _filter.sections.contains(s),
                onSelected: (_) => _toggleSection(s),
              ),
          ],
        ),
        SizedBox(height: 14.h),
        Row(
          children: [
            Expanded(
              child: NeonButton(
                label: 'Download PDF',
                icon: Icons.download_rounded,
                loading: _exporting,
                onPressed: _data == null ? null : () => _exportPdf(preview: false),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: NeonButton(
                label: 'Print / Preview',
                icon: Icons.print_rounded,
                variant: NeonVariant.ghost,
                loading: _exporting,
                onPressed: _data == null ? null : () => _exportPdf(preview: true),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        if (_loading)
          Padding(padding: EdgeInsets.only(top: 60.h), child: const LoadingView())
        else if (_error != null)
          ErrorView(message: _error!, onRetry: _loadReport)
        else if (_data != null) ...[
          GridView.count(
            crossAxisCount: wide ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8.h,
            crossAxisSpacing: 8.w,
            childAspectRatio: wide ? 1.85 : 1.75,
            children: [
              StatTile(
                label: 'Total Target',
                value: _data!.totalTarget.toStringAsFixed(0),
                unit: 'EGP',
                icon: Icons.track_changes_rounded,
              ),
              StatTile(
                label: 'Achieved',
                value: _data!.totalAchieved.toStringAsFixed(0),
                unit: 'EGP',
                icon: Icons.payments_rounded,
                color: AppColors.success,
              ),
              StatTile(
                label: 'Active Coaches',
                value: '${_data!.totalCoaches}',
                icon: Icons.sports_rounded,
                color: AppColors.violet,
              ),
              StatTile(
                label: 'Completed Sessions',
                value: '${_data!.totalCompletedSessions}',
                icon: Icons.task_alt_rounded,
                color: AppColors.gold,
              ),
            ],
          ),
          if (_filter.sections.contains(ReportSection.salesAndTargets)) ...[
            const SectionHeader(title: 'Branches Summary'),
            for (final b in _data!.branches)
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: HudCard(
                  padding: EdgeInsets.all(12.r),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.branchName, style: AppTypography.title),
                            Text(
                              'Cash: ${b.cashTotal.toStringAsFixed(0)} · InstaPay: ${b.instapayTotal.toStringAsFixed(0)}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${b.achievedAmount.toStringAsFixed(0)} / ${b.targetAmount.toStringAsFixed(0)}',
                            style: AppTypography.label.copyWith(color: AppColors.primary),
                          ),
                          Text(
                            '${b.achievementPct.toStringAsFixed(0)}%',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SectionHeader(title: 'Coaches Breakdown'),
          for (final c in _data!.coaches)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: HudCard(
                padding: EdgeInsets.all(12.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${c.name} · ${c.branchName}',
                            style: AppTypography.title.copyWith(fontSize: 14),
                          ),
                        ),
                        HudBadge(
                          text: '${c.achievementPct.toStringAsFixed(0)}% target',
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Revenue: ${c.achievedAmount.toStringAsFixed(0)} EGP · '
                      'Sessions: ${c.completedSessions} (${c.oneToOneSessions} 1:1, ${c.groupSessions} grp) · '
                      'Off/Leave: ${c.offAndLeaveDays}d · Breaks: ${c.breaksCount}',
                      style: AppTypography.caption,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );

    if (widget.embedded) return body;
    return HudScaffold(title: 'PDF Reports', body: body);
  }
}
