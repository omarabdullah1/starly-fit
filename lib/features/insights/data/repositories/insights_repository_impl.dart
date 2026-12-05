import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../booking/data/repositories/booking_repository.dart';
import '../../../breaks/data/models/break_record.dart';
import '../../../breaks/data/repositories/breaks_repository.dart';
import '../../../clients/data/models/body_metric.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/repositories/clients_repository.dart';
import '../../../requests/data/models/app_request.dart';
import '../../../team/data/models/branch.dart';
import '../../../team/data/repositories/team_repository.dart';
import '../models/insights.dart';
import 'insights_repository.dart';

/// Computes analytics client-side from Supabase data.
///
/// Member score = fat% lost x4 + muscle kg gained x5 + sessions x0.5
/// + check-ins x1. Trainer score = average member score + sessions
/// delivered this month x0.3.
class InsightsRepositoryImpl implements InsightsRepository {
  InsightsRepositoryImpl({
    required TeamRepository team,
    required ClientsRepository clients,
    required BookingRepository booking,
    required BreaksRepository breaks,
    SupabaseClient? client,
  })  : _team = team,
        _clients = clients,
        _booking = booking,
        _breaks = breaks,
        _sb = client ?? Supabase.instance.client;

  final TeamRepository _team;
  final ClientsRepository _clients;
  final BookingRepository _booking;
  final BreaksRepository _breaks;
  final SupabaseClient _sb;

  @override
  Future<Result<BranchInsights>> load({String? branchId}) => guard(() async {
        final today = DateX.today();
        final weekStart = DateX.weekStart(today);
        final weekEnd = weekStart.add(const Duration(days: 6));
        final monthStart = DateTime(today.year, today.month);

        final results = await Future.wait([
          _team.fetchCrew(branchId: branchId),
          _clients.fetchClients(branchId: branchId),
          _booking.fetchBranchRange(
            branchId,
            DateX.dayKey(monthStart.isBefore(weekStart) ? monthStart : weekStart),
            DateX.dayKey(weekEnd),
          ),
          _breaks.fetchBranchRange(
            branchId,
            DateX.dayKey(today),
            DateX.dayKey(today),
          ),
          _pendingRequests(branchId),
          if (branchId == null) _team.fetchBranches() else Future.value(<Branch>[]),
        ]);

        final crew = results[0] as List<AppUser>;
        final clients = results[1] as List<Client>;
        final sessions = results[2] as List<TrainingSession>;
        final breaks = results[3] as List<BreakRecord>;
        final pending = results[4] as List<AppRequest>;
        final branches = results[5] as List<Branch>;

        final metricLists = await Future.wait(
          clients.map((c) => _clients.fetchMetrics(c.id)),
        );
        final metricsByClient = {
          for (var i = 0; i < clients.length; i++)
            clients[i].id: metricLists[i],
        };

        final overall = _compute(
          branchId: branchId,
          branchName: branchId == null ? 'All Branches' : 'Branch',
          crew: crew,
          clients: clients,
          sessions: sessions,
          breaks: breaks,
          pending: pending,
          metricsByClient: metricsByClient,
          weekStart: weekStart,
          monthStart: monthStart,
        );

        if (branchId != null) return overall;

        final perBranch = branches
            .map(
              (b) => _compute(
                branchId: b.id,
                branchName: b.name,
                crew: crew.where((u) => u.branchId == b.id).toList(),
                clients: clients.where((c) => c.branchId == b.id).toList(),
                sessions: sessions.where((s) => s.branchId == b.id).toList(),
                breaks: breaks.where((x) => x.branchId == b.id).toList(),
                pending: pending.where((r) => r.branchId == b.id).toList(),
                metricsByClient: metricsByClient,
                weekStart: weekStart,
                monthStart: monthStart,
              ),
            )
            .toList();

        return BranchInsights(
          branchId: null,
          branchName: overall.branchName,
          trainers: overall.trainers,
          assistants: overall.assistants,
          members: overall.members,
          oneToOneMembers: overall.oneToOneMembers,
          groupMembers: overall.groupMembers,
          sessionsThisWeek: overall.sessionsThisWeek,
          completedThisMonth: overall.completedThisMonth,
          bookedHoursThisWeek: overall.bookedHoursThisWeek,
          breaksToday: overall.breaksToday,
          breakMinutesToday: overall.breakMinutesToday,
          pendingRequests: overall.pendingRequests,
          avgFatDelta: overall.avgFatDelta,
          avgMuscleDelta: overall.avgMuscleDelta,
          trainerBoard: overall.trainerBoard,
          memberBoard: overall.memberBoard,
          weeklySessions: overall.weeklySessions,
          branches: perBranch,
        );
      });

  Future<List<AppRequest>> _pendingRequests(String? branchId) async {
    var q = _sb.from(SupabaseTables.requests).select().like('status', 'pending%');
    if (branchId != null) q = q.eq('branch_id', branchId);
    final rows = await q;
    return List<Map<String, dynamic>>.from(rows)
        .map(AppRequest.fromRow)
        .where((r) => r.status.isPending)
        .toList();
  }

  BranchInsights _compute({
    required String? branchId,
    required String branchName,
    required List<AppUser> crew,
    required List<Client> clients,
    required List<TrainingSession> sessions,
    required List<BreakRecord> breaks,
    required List<AppRequest> pending,
    required Map<String, List<BodyMetric>> metricsByClient,
    required DateTime weekStart,
    required DateTime monthStart,
  }) {
    final weekStartKey = DateX.dayKey(weekStart);
    final weekEndKey = DateX.dayKey(weekStart.add(const Duration(days: 6)));
    final monthKey = DateX.dayKey(monthStart);

    final weekSessions = sessions
        .where(
          (s) =>
              s.dayKey.compareTo(weekStartKey) >= 0 &&
              s.dayKey.compareTo(weekEndKey) <= 0,
        )
        .toList();
    final monthCompleted = sessions
        .where(
          (s) =>
              s.dayKey.compareTo(monthKey) >= 0 &&
              s.status == SessionStatus.completed,
        )
        .toList();

    final weekly = List<int>.filled(7, 0);
    for (final s in weekSessions) {
      final idx = s.startAt.weekday - 1;
      weekly[idx] += 1;
    }

    // Member board.
    final memberEntries = <LeaderboardEntry>[];
    final fatDeltas = <double>[];
    final muscleDeltas = <double>[];
    for (final c in clients) {
      final ms = metricsByClient[c.id] ?? const [];
      double? fatDelta;
      double? muscleDelta;
      double? weightDelta;
      if (ms.length >= 2) {
        fatDelta = _delta(ms, (m) => m.bodyFatPct);
        muscleDelta = _delta(ms, (m) => m.muscleMassKg);
        weightDelta = _delta(ms, (m) => m.weightKg);
      }
      if (fatDelta != null) fatDeltas.add(fatDelta);
      if (muscleDelta != null) muscleDeltas.add(muscleDelta);
      final score =
          (-(fatDelta ?? 0)) * 4 +
          (muscleDelta ?? 0) * 5 +
          c.sessionsCompleted * 0.5 +
          c.metricsCount * 1;
      memberEntries.add(
        LeaderboardEntry(
          id: c.id,
          name: c.name,
          subtitle: c.trainerName,
          gender: c.gender,
          score: double.parse(score.toStringAsFixed(1)),
          fatDelta: fatDelta,
          muscleDelta: muscleDelta,
          weightDelta: weightDelta,
          sessions: c.sessionsCompleted,
        ),
      );
    }
    memberEntries.sort((a, b) => b.score.compareTo(a.score));

    // Trainer board.
    final trainers = crew.where((u) => u.role.isTrainer).toList();
    final trainerEntries = trainers.map((t) {
      final mine = memberEntries.where(
        (e) => clients.any(
          (c) =>
              c.id == e.id &&
              (c.trainerId == t.uid || c.allTrainerIds.contains(t.uid)),
        ),
      );
      final avg = mine.isEmpty
          ? 0.0
          : mine.map((e) => e.score).reduce((a, b) => a + b) / mine.length;
      final delivered = monthCompleted.where((s) => s.trainerId == t.uid).length;
      final fat = _avg(mine.map((e) => e.fatDelta));
      final muscle = _avg(mine.map((e) => e.muscleDelta));
      return LeaderboardEntry(
        id: t.uid,
        name: t.name,
        subtitle: '${mine.length} members',
        gender: t.gender,
        score: double.parse((avg + delivered * 0.3).toStringAsFixed(1)),
        fatDelta: fat,
        muscleDelta: muscle,
        sessions: delivered,
        members: mine.length,
      );
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    return BranchInsights(
      branchId: branchId,
      branchName: branchName,
      trainers: trainers.length,
      assistants: crew.where((u) => u.role.isAssistant).length,
      members: clients.length,
      oneToOneMembers: clients.where((c) {
        final plans = c.allPlans.where(
          (p) => branchId == null || p.branchId == null || p.branchId!.isEmpty || p.branchId == branchId,
        );
        return plans.isEmpty
            ? c.trainingType == TrainingType.oneToOne
            : plans.any((p) => p.trainingType == TrainingType.oneToOne);
      }).length,
      groupMembers: clients.where((c) {
        final plans = c.allPlans.where(
          (p) => branchId == null || p.branchId == null || p.branchId!.isEmpty || p.branchId == branchId,
        );
        return plans.isEmpty
            ? c.trainingType == TrainingType.group
            : plans.any((p) => p.trainingType == TrainingType.group);
      }).length,
      sessionsThisWeek: weekSessions.length,
      bookedHoursThisWeek:
          weekSessions.fold(0, (acc, s) => acc + s.clientIds.length),
      completedThisMonth: monthCompleted.length,
      breaksToday: breaks
          .where(
            (b) =>
                b.status == BreakStatus.completed ||
                b.status == BreakStatus.active,
          )
          .length,
      breakMinutesToday: breaks.fold(0, (acc, b) => acc + b.usedMinutes),
      pendingRequests: pending.length,
      avgFatDelta: _avg(fatDeltas),
      avgMuscleDelta: _avg(muscleDeltas),
      trainerBoard: trainerEntries,
      memberBoard: memberEntries,
      weeklySessions: weekly,
    );
  }

  double? _delta(List<BodyMetric> ms, double? Function(BodyMetric) read) {
    final values = ms.map(read).whereType<double>().toList();
    if (values.length < 2) return null;
    return double.parse((values.last - values.first).toStringAsFixed(1));
  }

  double? _avg(Iterable<double?> xs) {
    final v = xs.whereType<double>().toList();
    if (v.isEmpty) return null;
    return double.parse((v.reduce((a, b) => a + b) / v.length).toStringAsFixed(1));
  }
}
