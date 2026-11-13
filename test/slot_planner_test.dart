import 'package:flutter_test/flutter_test.dart';
import 'package:starly_fit/core/utils/date_x.dart';
import 'package:starly_fit/features/auth/data/models/app_user.dart';
import 'package:starly_fit/features/auth/data/models/user_role.dart';
import 'package:starly_fit/features/booking/data/models/hour_slot.dart';
import 'package:starly_fit/features/booking/data/models/slot_planner.dart';
import 'package:starly_fit/features/booking/data/models/training_session.dart';
import 'package:starly_fit/features/clients/data/models/client.dart';

void main() {
  // Monday 2030-01-07, trainer works Mon-Fri 9..13.
  final day = DateTime(2030, 1, 7);
  final dayKey = DateX.dayKey(day);
  final now = DateTime(2030, 1, 7, 10, 30);
  const trainer = AppUser(
    uid: 't1',
    role: UserRole.trainer,
    name: 'Coach',
    schedule: WorkSchedule(days: [1, 2, 3, 4, 5], startHour: 9, endHour: 13),
  );

  TrainingSession session(int hour, TrainingType type, List<String> clients) =>
      TrainingSession(
        id: 's$hour',
        trainerId: 't1',
        branchId: 'b1',
        dayKey: dayKey,
        hour: hour,
        type: type,
        clientIds: clients,
      );

  test('maps every working hour to the right state', () {
    final slots = SlotPlanner.plan(
      trainer: trainer,
      day: day,
      now: now,
      clientId: 'me',
      sessions: [
        session(9, TrainingType.oneToOne, ['me']),
        session(11, TrainingType.group, ['a', 'b']),
        session(12, TrainingType.oneToOne, ['x']),
      ],
    );
    expect(slots.map((s) => s.hour), [9, 10, 11, 12]);
    expect(slots[0].state, SlotState.mine); // mine even though past
    expect(slots[1].state, SlotState.past);
    expect(slots[2].state, SlotState.groupOpen);
    expect(slots[3].state, SlotState.taken);
  });

  test('full group is taken', () {
    final slots = SlotPlanner.plan(
      trainer: trainer,
      day: day,
      now: now,
      clientId: 'me',
      sessions: [session(11, TrainingType.group, ['a', 'b', 'c', 'd', 'e'])],
    );
    expect(slots.firstWhere((s) => s.hour == 11).state, SlotState.taken);
    expect(slots.firstWhere((s) => s.hour == 12).state, SlotState.free);
  });

  test('off day produces request slots', () {
    final saturday = DateTime(2030, 1, 12);
    final slots = SlotPlanner.plan(
      trainer: trainer,
      day: saturday,
      now: now,
      clientId: 'me',
      sessions: const [],
    );
    expect(slots.every((s) => s.state == SlotState.offDay), isTrue);
  });

  test('cover session and pending request show on the member calendar', () {
    final saturday = DateTime(2030, 1, 12);
    final coverSession = TrainingSession(
      id: 'c',
      trainerId: 'cover',
      branchId: 'b1',
      dayKey: DateX.dayKey(saturday),
      hour: 10,
      type: TrainingType.oneToOne,
      clientIds: const ['me'],
      status: SessionStatus.pending,
      pendingClientIds: const ['me'],
    );
    final slots = SlotPlanner.plan(
      trainer: trainer,
      day: saturday,
      now: now,
      clientId: 'me',
      sessions: const [],
      mySessions: [coverSession],
      requestedHours: {11},
    );
    final at10 = slots.firstWhere((s) => s.hour == 10);
    expect(at10.state, SlotState.mine);
    expect(at10.isCover('t1'), isTrue);
    expect(at10.session!.isPendingFor('me'), isTrue);
    expect(slots.firstWhere((s) => s.hour == 11).state, SlotState.requested);
    expect(slots.firstWhere((s) => s.hour == 9).state, SlotState.offDay);
  });
}
