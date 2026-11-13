import 'package:equatable/equatable.dart';

import '../../../../core/utils/date_x.dart';
import '../../../booking/data/models/training_session.dart';

/// Time window for history / stats.
enum StatsPeriod {
  week('This week'),
  month('This month'),
  all('All time');

  const StatsPeriod(this.label);
  final String label;

  /// Inclusive `yyyy-MM-dd` bounds, null for all time.
  (String, String)? range([DateTime? now]) {
    final today = DateX.dateOnly(now ?? DateTime.now());
    switch (this) {
      case StatsPeriod.week:
        final start = DateX.weekStart(today);
        return (DateX.dayKey(start), DateX.dayKey(start.add(const Duration(days: 6))));
      case StatsPeriod.month:
        final start = DateTime(today.year, today.month);
        final end = DateTime(today.year, today.month + 1, 0);
        return (DateX.dayKey(start), DateX.dayKey(end));
      case StatsPeriod.all:
        return null;
    }
  }

  bool contains(String dayKey, [DateTime? now]) {
    final r = range(now);
    if (r == null) return true;
    return dayKey.compareTo(r.$1) >= 0 && dayKey.compareTo(r.$2) <= 0;
  }
}

/// How one session looks from the viewer's side.
enum SessionOutcome {
  completed('Done'),
  upcoming('Booked'),
  pending('Pending'),
  unmarked('Unmarked'),
  missed('Missed');

  const SessionOutcome(this.label);
  final String label;

  static SessionOutcome of(TrainingSession s, {String? clientId, DateTime? now}) {
    final current = now ?? DateTime.now();
    if (s.status == SessionStatus.completed) {
      if (clientId != null && s.attendedIds.isNotEmpty && !s.attendedIds.contains(clientId)) {
        return SessionOutcome.missed;
      }
      return SessionOutcome.completed;
    }
    if (clientId != null ? s.isPendingFor(clientId) : s.isPending) return SessionOutcome.pending;
    if (s.startAt.isAfter(current)) return SessionOutcome.upcoming;
    return SessionOutcome.unmarked;
  }
}

/// Per-person row (a member for trainer views, a trainer for member and
/// branch views).
class PersonStat extends Equatable {
  const PersonStat({
    required this.id,
    required this.name,
    this.total = 0,
    this.completed = 0,
    this.upcoming = 0,
    this.members = 0,
    this.cover = false,
  });

  final String id;
  final String name;
  final int total;
  final int completed;
  final int upcoming;

  /// Distinct members trained (trainer rows in branch views).
  final int members;

  /// Member view: sessions with a cover trainer (not the assigned coach).
  final bool cover;

  @override
  List<Object?> get props => [id, name, total, completed, upcoming, members, cover];
}

/// Aggregated counts for a list of sessions.
class SessionStats extends Equatable {
  const SessionStats({
    this.total = 0,
    this.completed = 0,
    this.upcoming = 0,
    this.pending = 0,
    this.unmarked = 0,
    this.people = 0,
    this.memberSpots = 0,
    this.breakdown = const [],
  });

  /// Sessions (hour slots) in the window.
  final int total;
  final int completed;
  final int upcoming;
  final int pending;

  /// Past sessions nobody marked as completed.
  final int unmarked;

  /// Distinct members (trainer / branch) or trainers (member).
  final int people;

  /// Trainer / branch: member places across all sessions (group = up to 5).
  final int memberSpots;

  final List<PersonStat> breakdown;

  /// A trainer's own sessions, broken down per member.
  factory SessionStats.forTrainer(List<TrainingSession> sessions, {DateTime? now}) {
    final active = sessions.where((s) => s.isActive).toList();
    final perMember = <String, _Acc>{};
    for (final s in active) {
      final outcome = SessionOutcome.of(s, now: now);
      for (final id in s.clientIds) {
        final acc = perMember.putIfAbsent(id, () => _Acc(id, s.clientNames[id] ?? 'Member'));
        acc.total++;
        if (s.status == SessionStatus.completed &&
            (s.attendedIds.isEmpty || s.attendedIds.contains(id))) {
          acc.completed++;
        }
        if (outcome == SessionOutcome.upcoming) acc.upcoming++;
      }
    }
    return SessionStats._count(active, now: now).copyWith(
      people: perMember.length,
      memberSpots: active.fold<int>(0, (a, s) => a + s.clientIds.length),
      breakdown: _sorted(perMember.values.map((a) => a.toStat())),
    );
  }

  /// A member's sessions, broken down per trainer (cover trainers flagged).
  factory SessionStats.forMember(
    List<TrainingSession> sessions, {
    required String clientId,
    String? ownTrainerId,
    DateTime? now,
  }) {
    final mine = sessions.where((s) => s.isActive && s.clientIds.contains(clientId)).toList();
    final perTrainer = <String, _Acc>{};
    var completed = 0, upcoming = 0, pending = 0, unmarked = 0;
    for (final s in mine) {
      final outcome = SessionOutcome.of(s, clientId: clientId, now: now);
      final acc = perTrainer.putIfAbsent(
        s.trainerId,
        () => _Acc(s.trainerId, s.trainerName ?? 'Coach', cover: s.trainerId != ownTrainerId),
      );
      acc.total++;
      switch (outcome) {
        case SessionOutcome.completed:
          acc.completed++;
          completed++;
        case SessionOutcome.upcoming:
          acc.upcoming++;
          upcoming++;
        case SessionOutcome.pending:
          pending++;
        case SessionOutcome.unmarked:
          unmarked++;
        case SessionOutcome.missed:
          break;
      }
    }
    return SessionStats(
      total: mine.length,
      completed: completed,
      upcoming: upcoming,
      pending: pending,
      unmarked: unmarked,
      people: perTrainer.length,
      breakdown: _sorted(perTrainer.values.map((a) => a.toStat())),
    );
  }

  /// Branch / organisation: per trainer (trainers without sessions included
  /// via [trainerNames]).
  factory SessionStats.forBranch(
    List<TrainingSession> sessions, {
    Map<String, String> trainerNames = const {},
    DateTime? now,
  }) {
    final active = sessions.where((s) => s.isActive).toList();
    final perTrainer = <String, _Acc>{
      for (final e in trainerNames.entries) e.key: _Acc(e.key, e.value),
    };
    final membersByTrainer = <String, Set<String>>{};
    final allMembers = <String>{};
    for (final s in active) {
      final acc = perTrainer.putIfAbsent(
        s.trainerId,
        () => _Acc(s.trainerId, s.trainerName ?? 'Coach'),
      );
      acc.total++;
      if (s.status == SessionStatus.completed) acc.completed++;
      if (SessionOutcome.of(s, now: now) == SessionOutcome.upcoming) acc.upcoming++;
      membersByTrainer.putIfAbsent(s.trainerId, () => {}).addAll(s.clientIds);
      allMembers.addAll(s.clientIds);
    }
    for (final e in membersByTrainer.entries) {
      perTrainer[e.key]!.members = e.value.length;
    }
    return SessionStats._count(active, now: now).copyWith(
      people: allMembers.length,
      memberSpots: active.fold<int>(0, (a, s) => a + s.clientIds.length),
      breakdown: _sorted(perTrainer.values.map((a) => a.toStat())),
    );
  }

  factory SessionStats._count(List<TrainingSession> active, {DateTime? now}) {
    var completed = 0, upcoming = 0, pending = 0, unmarked = 0;
    for (final s in active) {
      switch (SessionOutcome.of(s, now: now)) {
        case SessionOutcome.completed:
          completed++;
        case SessionOutcome.upcoming:
          upcoming++;
        case SessionOutcome.pending:
          pending++;
        case SessionOutcome.unmarked:
          unmarked++;
        case SessionOutcome.missed:
          break;
      }
    }
    return SessionStats(
      total: active.length,
      completed: completed,
      upcoming: upcoming,
      pending: pending,
      unmarked: unmarked,
    );
  }

  SessionStats copyWith({int? people, int? memberSpots, List<PersonStat>? breakdown}) =>
      SessionStats(
        total: total,
        completed: completed,
        upcoming: upcoming,
        pending: pending,
        unmarked: unmarked,
        people: people ?? this.people,
        memberSpots: memberSpots ?? this.memberSpots,
        breakdown: breakdown ?? this.breakdown,
      );

  static List<PersonStat> _sorted(Iterable<PersonStat> rows) => rows.toList()
    ..sort((a, b) {
      final c = b.total.compareTo(a.total);
      return c != 0 ? c : a.name.compareTo(b.name);
    });

  @override
  List<Object?> get props => [
    total,
    completed,
    upcoming,
    pending,
    unmarked,
    people,
    memberSpots,
    breakdown,
  ];
}

class _Acc {
  _Acc(this.id, this.name, {this.cover = false});

  final String id;
  final String name;
  final bool cover;
  int total = 0;
  int completed = 0;
  int upcoming = 0;
  int members = 0;

  PersonStat toStat() => PersonStat(
    id: id,
    name: name,
    total: total,
    completed: completed,
    upcoming: upcoming,
    members: members,
    cover: cover,
  );
}
