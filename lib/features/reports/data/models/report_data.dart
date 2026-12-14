/// Sections that the PT Director / Manager can include in a PDF report.
enum ReportSection {
  salesAndTargets('Sales & Targets'),
  coachesAndAttendance('Coaches & Attendance'),
  completedSessions('Completed Sessions');

  const ReportSection(this.label);
  final String label;
}

class DirectorReportFilter {
  const DirectorReportFilter({
    required this.year,
    required this.month,
    this.branchId,
    this.trainerId,
    this.sections = const {
      ReportSection.salesAndTargets,
      ReportSection.coachesAndAttendance,
      ReportSection.completedSessions,
    },
  });

  final int year;
  final int month;
  final String? branchId;
  final String? trainerId;
  final Set<ReportSection> sections;

  DirectorReportFilter copyWith({
    int? year,
    int? month,
    String? branchId,
    bool clearBranch = false,
    String? trainerId,
    bool clearTrainer = false,
    Set<ReportSection>? sections,
  }) =>
      DirectorReportFilter(
        year: year ?? this.year,
        month: month ?? this.month,
        branchId: clearBranch ? null : (branchId ?? this.branchId),
        trainerId: clearTrainer ? null : (trainerId ?? this.trainerId),
        sections: sections ?? this.sections,
      );
}

class BranchReportSummary {
  const BranchReportSummary({
    required this.branchId,
    required this.branchName,
    required this.targetAmount,
    required this.achievedAmount,
    required this.cashTotal,
    required this.cashCount,
    required this.instapayTotal,
    required this.instapayCount,
    required this.activeCoaches,
    required this.completedSessions,
    required this.attendedSlots,
  });

  final String branchId;
  final String branchName;
  final double targetAmount;
  final double achievedAmount;
  final double cashTotal;
  final int cashCount;
  final double instapayTotal;
  final int instapayCount;
  final int activeCoaches;
  final int completedSessions;
  final int attendedSlots;

  double get remainingAmount =>
      (targetAmount - achievedAmount).clamp(0, double.infinity);

  double get achievementPct =>
      targetAmount <= 0 ? 0 : (achievedAmount / targetAmount * 100);
}

class CoachReportRow {
  const CoachReportRow({
    required this.uid,
    required this.name,
    required this.branchId,
    required this.branchName,
    required this.roleLabel,
    required this.active,
    required this.targetAmount,
    required this.achievedAmount,
    required this.cashTotal,
    required this.instapayTotal,
    required this.offAndLeaveDays,
    required this.breaksCount,
    required this.breakMinutes,
    required this.completedSessions,
    required this.oneToOneSessions,
    required this.groupSessions,
    required this.attendedSlots,
  });

  final String uid;
  final String name;
  final String branchId;
  final String branchName;
  final String roleLabel;
  final bool active;
  final double targetAmount;
  final double achievedAmount;
  final double cashTotal;
  final double instapayTotal;
  final int offAndLeaveDays;
  final int breaksCount;
  final int breakMinutes;
  final int completedSessions;
  final int oneToOneSessions;
  final int groupSessions;
  final int attendedSlots;

  double get achievementPct =>
      targetAmount <= 0 ? 0 : (achievedAmount / targetAmount * 100);
}

class DirectorReportData {
  const DirectorReportData({
    required this.filter,
    required this.scopeLabel,
    required this.generatedAt,
    required this.generatedBy,
    required this.branches,
    required this.coaches,
  });

  final DirectorReportFilter filter;
  final String scopeLabel;
  final DateTime generatedAt;
  final String generatedBy;
  final List<BranchReportSummary> branches;
  final List<CoachReportRow> coaches;

  double get totalTarget => branches.fold(0.0, (s, b) => s + b.targetAmount);
  double get totalAchieved => branches.fold(0.0, (s, b) => s + b.achievedAmount);
  double get totalCash => branches.fold(0.0, (s, b) => s + b.cashTotal);
  double get totalInstapay => branches.fold(0.0, (s, b) => s + b.instapayTotal);
  int get totalCoaches => coaches.where((c) => c.active).length;
  int get totalCompletedSessions =>
      branches.fold(0, (s, b) => s + b.completedSessions);
  int get totalAttendedSlots => branches.fold(0, (s, b) => s + b.attendedSlots);
}
