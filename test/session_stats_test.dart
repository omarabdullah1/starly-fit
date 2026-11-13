import 'package:flutter_test/flutter_test.dart';
import 'package:starly_fit/features/booking/data/models/training_session.dart';
import 'package:starly_fit/features/clients/data/models/client.dart';
import 'package:starly_fit/features/history/data/models/session_stats.dart';

void main() {
  final now = DateTime(2030, 1, 9, 12); // Wednesday

  TrainingSession s(
    String id,
    String trainer,
    String day,
    int hour,
    List<String> clients, {
    SessionStatus status = SessionStatus.booked,
    List<String> attended = const [],
    TrainingType type = TrainingType.oneToOne,
  }) => TrainingSession(
    id: id,
    trainerId: trainer,
    trainerName: trainer.toUpperCase(),
    branchId: 'b1',
    dayKey: day,
    hour: hour,
    type: type,
    clientIds: clients,
    clientNames: {for (final c in clients) c: c.toUpperCase()},
    attendedIds: attended,
    status: status,
  );

  final sessions = [
    s('1', 't1', '2030-01-07', 10, ['a'], status: SessionStatus.completed, attended: ['a']),
    s(
      '2',
      't1',
      '2030-01-08',
      10,
      ['a', 'b'],
      status: SessionStatus.completed,
      attended: ['a'],
      type: TrainingType.group,
    ),
    s('3', 't1', '2030-01-08', 11, ['b']), // past, unmarked
    s('4', 't1', '2030-01-10', 10, ['a']), // upcoming
    s('5', 'cover', '2030-01-12', 10, ['a'], status: SessionStatus.pending),
  ];

  test('trainer stats per member', () {
    final stats = SessionStats.forTrainer(
      sessions.where((x) => x.trainerId == 't1').toList(),
      now: now,
    );
    expect(stats.total, 4);
    expect(stats.completed, 2);
    expect(stats.upcoming, 1);
    expect(stats.unmarked, 1);
    expect(stats.people, 2);
    expect(stats.memberSpots, 5);
    final a = stats.breakdown.firstWhere((p) => p.id == 'a');
    expect(a.total, 3);
    expect(a.completed, 2);
    final b = stats.breakdown.firstWhere((p) => p.id == 'b');
    expect(b.completed, 0); // did not attend the group session
  });

  test('member stats per trainer flag cover sessions', () {
    final stats = SessionStats.forMember(sessions, clientId: 'a', ownTrainerId: 't1', now: now);
    expect(stats.total, 4);
    expect(stats.completed, 2);
    expect(stats.upcoming, 1);
    expect(stats.pending, 1);
    expect(stats.people, 2);
    expect(stats.breakdown.firstWhere((p) => p.id == 'cover').cover, isTrue);
    expect(stats.breakdown.firstWhere((p) => p.id == 't1').cover, isFalse);
  });

  test('branch stats include trainers without sessions', () {
    final stats = SessionStats.forBranch(
      sessions,
      trainerNames: {'t1': 'T1', 't2': 'T2'},
      now: now,
    );
    expect(stats.total, 5);
    expect(stats.people, 2);
    expect(stats.breakdown.firstWhere((p) => p.id == 't1').members, 2);
    expect(stats.breakdown.firstWhere((p) => p.id == 't2').total, 0);
  });

  test('periods', () {
    expect(StatsPeriod.week.range(now), ('2030-01-07', '2030-01-13'));
    expect(StatsPeriod.month.range(now), ('2030-01-01', '2030-01-31'));
    expect(StatsPeriod.all.range(now), isNull);
    expect(StatsPeriod.week.contains('2030-01-14', now), isFalse);
  });
}
