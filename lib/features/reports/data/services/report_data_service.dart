import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/utils/date_x.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../breaks/data/repositories/breaks_repository.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../../requests/data/models/app_request.dart';
import '../../../targets/data/models/branch_target.dart';
import '../../../team/data/repositories/team_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/report_data.dart';

/// Aggregates monthly branch & coach metrics for Director/Manager PDF reports.
class ReportDataService {
  ReportDataService({
    required TeamRepository team,
    required ClientsRepository clients,
    required BookingRepository booking,
    required BreaksRepository breaks,
    SupabaseClient? client,
  }) : _team = team,
       _clients = clients,
       _booking = booking,
       _breaks = breaks,
       _sb = client ?? Supabase.instance.client;

  final TeamRepository _team;
  final ClientsRepository _clients;
  final BookingRepository _booking;
  final BreaksRepository _breaks;
  final SupabaseClient _sb;

  Future<DirectorReportData> build({
    required DirectorReportFilter filter,
    required AppUser actor,
  }) async {
    final start = DateTime(filter.year, filter.month, 1);
    final end = DateTime(filter.year, filter.month + 1, 0);
    final fromDay = DateX.dayKey(start);
    final toDay = DateX.dayKey(end);
    final monthPrefix =
        '${filter.year}-${filter.month.toString().padLeft(2, '0')}-';

    final allBranches = await _team.fetchBranches();
    final branches = filter.branchId != null
        ? allBranches.where((b) => b.id == filter.branchId).toList()
        : allBranches;
    final branchNames = {for (final b in allBranches) b.id: b.name};

    final crewFuture = _team.fetchCrew(branchId: filter.branchId);
    final clientsFuture = _clients.fetchClients(branchId: filter.branchId);
    final sessionsFuture = _booking.fetchBranchRange(
      filter.branchId,
      fromDay,
      toDay,
    );
    final breaksFuture = _breaks.fetchBranchRange(
      filter.branchId,
      fromDay,
      toDay,
    );
    final targetsFuture = _sb
        .from(SupabaseTables.targets)
        .select()
        .eq('year', filter.year)
        .eq('month', filter.month);
    final leavesFuture = _sb
        .from(SupabaseTables.requests)
        .select()
        .eq('type', RequestType.leave.key)
        .eq('status', RequestStatus.approved.key);

    final crew = await crewFuture;
    final clients = await clientsFuture;
    final sessions = await sessionsFuture;
    final breaks = await breaksFuture;
    final targetRows = List<Map<String, dynamic>>.from(await targetsFuture);
    final leaveRows = List<Map<String, dynamic>>.from(await leavesFuture);

    final targetsByBranch = {
      for (final row in targetRows)
        BranchTarget.fromRow(row).branchId: BranchTarget.fromRow(row),
    };
    final leaves = leaveRows.map(AppRequest.fromRow).toList();

    final coachesList = crew
        .where((u) => !u.role.isDirector)
        .where((u) => filter.trainerId == null || u.uid == filter.trainerId)
        .toList();

    // Per-coach payment & revenue breakdown from activated plans in selected month
    final cashByCoach = <String, double>{};
    final cashCountByBranch = <String, int>{};
    final cashTotalByBranch = <String, double>{};
    final instaByCoach = <String, double>{};
    final instaCountByBranch = <String, int>{};
    final instaTotalByBranch = <String, double>{};

    for (final c in clients) {
      for (final plan in c.allPlans) {
        final at = plan.activatedAt;
        if (at == null || at.year != filter.year || at.month != filter.month) {
          continue;
        }
        if (filter.trainerId != null && plan.trainerId != filter.trainerId) {
          continue;
        }
        final bId = plan.branchId ?? c.branchId;
        final paid = plan.paidAmount > 0 ? plan.paidAmount : plan.packagePrice;
        final pm = (plan.paymentMethod ?? c.paymentMethod ?? 'cash').toLowerCase();
        if (pm == 'instapay') {
          instaByCoach[plan.trainerId] = (instaByCoach[plan.trainerId] ?? 0) + paid;
          instaTotalByBranch[bId] = (instaTotalByBranch[bId] ?? 0) + paid;
          instaCountByBranch[bId] = (instaCountByBranch[bId] ?? 0) + 1;
        } else {
          cashByCoach[plan.trainerId] = (cashByCoach[plan.trainerId] ?? 0) + paid;
          cashTotalByBranch[bId] = (cashTotalByBranch[bId] ?? 0) + paid;
          cashCountByBranch[bId] = (cashCountByBranch[bId] ?? 0) + 1;
        }
      }
    }

    // Completed sessions per coach & branch
    final completedSessions =
        sessions.where((s) => s.status == SessionStatus.completed).toList();
    final coachCompleted = <String, int>{};
    final coachOneToOne = <String, int>{};
    final coachGroup = <String, int>{};
    final coachAttended = <String, int>{};
    final branchCompleted = <String, int>{};
    final branchAttended = <String, int>{};

    for (final s in completedSessions) {
      if (filter.trainerId != null && s.trainerId != filter.trainerId) continue;
      final attended =
          s.attendedIds.isNotEmpty ? s.attendedIds.length : s.clientIds.length;
      coachCompleted[s.trainerId] = (coachCompleted[s.trainerId] ?? 0) + 1;
      if (s.type == TrainingType.group) {
        coachGroup[s.trainerId] = (coachGroup[s.trainerId] ?? 0) + 1;
      } else {
        coachOneToOne[s.trainerId] = (coachOneToOne[s.trainerId] ?? 0) + 1;
      }
      coachAttended[s.trainerId] = (coachAttended[s.trainerId] ?? 0) + attended;
      branchCompleted[s.branchId] = (branchCompleted[s.branchId] ?? 0) + 1;
      branchAttended[s.branchId] = (branchAttended[s.branchId] ?? 0) + attended;
    }

    // Breaks per coach
    final coachBreaksCount = <String, int>{};
    final coachBreakMins = <String, int>{};
    for (final b in breaks) {
      if (filter.trainerId != null && b.trainerId != filter.trainerId) continue;
      final mins = b.usedMinutes > 0 ? b.usedMinutes : b.plannedMinutes;
      coachBreaksCount[b.trainerId] = (coachBreaksCount[b.trainerId] ?? 0) + 1;
      coachBreakMins[b.trainerId] = (coachBreakMins[b.trainerId] ?? 0) + mins;
    }

    int countLeaveDays(AppUser u) {
      final days = <String>{
        for (final d in u.offDates)
          if (d.startsWith(monthPrefix)) d,
      };
      for (final l in leaves) {
        if (l.createdById != u.uid || l.fromDay == null) continue;
        final from = DateX.parseDay(l.fromDay!);
        final to = DateX.parseDay(l.toDay ?? l.fromDay!);
        for (
          var cur = from;
          !cur.isAfter(to);
          cur = cur.add(const Duration(days: 1))
        ) {
          if (cur.year == filter.year && cur.month == filter.month) {
            days.add(DateX.dayKey(cur));
          }
        }
      }
      return days.length;
    }

    final coachRows = coachesList.map((u) {
      final bId = u.branchId ?? '';
      final bt = targetsByBranch[bId];
      final target = bt?.targetFor(u.uid) ?? 0;
      final achievedFromTarget = bt?.achievedFor(u.uid) ?? 0;
      final cash = cashByCoach[u.uid] ?? 0;
      final insta = instaByCoach[u.uid] ?? 0;
      final achieved = achievedFromTarget > 0 ? achievedFromTarget : (cash + insta);
      return CoachReportRow(
        uid: u.uid,
        name: u.name,
        branchId: bId,
        branchName: branchNames[bId] ?? 'Branch',
        roleLabel: u.role.label,
        active: u.active,
        targetAmount: target,
        achievedAmount: achieved,
        cashTotal: cash,
        instapayTotal: insta,
        offAndLeaveDays: countLeaveDays(u),
        breaksCount: coachBreaksCount[u.uid] ?? 0,
        breakMinutes: coachBreakMins[u.uid] ?? 0,
        completedSessions: coachCompleted[u.uid] ?? 0,
        oneToOneSessions: coachOneToOne[u.uid] ?? 0,
        groupSessions: coachGroup[u.uid] ?? 0,
        attendedSlots: coachAttended[u.uid] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.achievedAmount.compareTo(a.achievedAmount));

    final branchSummaries = branches.map((b) {
      final bt = targetsByBranch[b.id];
      final branchCoaches = coachRows.where((c) => c.branchId == b.id).toList();
      final target = filter.trainerId != null
          ? branchCoaches.fold(0.0, (s, c) => s + c.targetAmount)
          : (bt?.totalTarget ?? 0);
      final achievedFromTarget = filter.trainerId != null
          ? branchCoaches.fold(0.0, (s, c) => s + c.achievedAmount)
          : (bt?.achievedTotal ?? 0);
      final cashTotal = cashTotalByBranch[b.id] ?? 0;
      final instaTotal = instaTotalByBranch[b.id] ?? 0;
      final achieved = achievedFromTarget > 0
          ? achievedFromTarget
          : (cashTotal + instaTotal);
      return BranchReportSummary(
        branchId: b.id,
        branchName: b.name,
        targetAmount: target,
        achievedAmount: achieved,
        cashTotal: cashTotal,
        cashCount: cashCountByBranch[b.id] ?? 0,
        instapayTotal: instaTotal,
        instapayCount: instaCountByBranch[b.id] ?? 0,
        activeCoaches: branchCoaches.where((c) => c.active).length,
        completedSessions: branchCompleted[b.id] ?? 0,
        attendedSlots: branchAttended[b.id] ?? 0,
      );
    }).toList();

    final scopeParts = <String>[
      if (filter.branchId == null)
        'All Branches'
      else
        (branchNames[filter.branchId!] ?? 'Branch'),
      if (filter.trainerId != null)
        coachesList.firstOrNull?.name ?? 'Coach',
    ];

    return DirectorReportData(
      filter: filter,
      scopeLabel: scopeParts.join(' · '),
      generatedAt: DateTime.now(),
      generatedBy: actor.name,
      branches: branchSummaries,
      coaches: coachRows,
    );
  }
}
