import '../../../../core/utils/date_x.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import 'hour_slot.dart';
import 'training_session.dart';

/// Pure booking rules: turns a trainer schedule + sessions into hour slots
/// from one member's perspective.
abstract final class SlotPlanner {
  /// [sessions] are the assigned trainer's sessions. [mySessions] are every
  /// session the member holds a spot in (including off-day cover trainers),
  /// and [requestedHours] the hours of this day with an off-day request in
  /// progress.
  static List<HourSlot> plan({
    required AppUser trainer,
    required DateTime day,
    required List<TrainingSession> sessions,
    required String clientId,
    List<TrainingSession> mySessions = const [],
    Set<int> requestedHours = const {},
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final dayKey = DateX.dayKey(day);
    final off = trainer.isOffOn(day, dayKey);
    final byHour = {
      for (final s in sessions)
        if (s.dayKey == dayKey && s.isActive) s.hour: s,
    };
    final mineByHour = {
      for (final s in mySessions)
        if (s.dayKey == dayKey && s.isActive && s.clientIds.contains(clientId)) s.hour: s,
    };

    // Working hours plus any extra hour the member holds with a cover trainer.
    final hours = {...trainer.schedule.hours, ...mineByHour.keys, ...requestedHours}.toList()
      ..sort();

    return [
      for (final hour in hours)
        _slot(
          hour: hour,
          start: DateTime(day.year, day.month, day.day, hour),
          session: mineByHour[hour] ?? byHour[hour],
          clientId: clientId,
          off: off,
          requested: requestedHours.contains(hour),
          now: current,
        ),
    ];
  }

  static HourSlot _slot({
    required int hour,
    required DateTime start,
    required TrainingSession? session,
    required String clientId,
    required bool off,
    required bool requested,
    required DateTime now,
  }) {
    final mine = session?.clientIds.contains(clientId) ?? false;
    if (mine) {
      return HourSlot(hour: hour, state: SlotState.mine, session: session);
    }
    if (start.isBefore(now)) {
      return HourSlot(hour: hour, state: SlotState.past, session: session);
    }
    if (requested) {
      return HourSlot(hour: hour, state: SlotState.requested, session: session);
    }
    if (off) {
      return HourSlot(hour: hour, state: SlotState.offDay, session: session);
    }
    if (session == null) return HourSlot(hour: hour, state: SlotState.free);
    if (session.type == TrainingType.group && !session.isFull) {
      return HourSlot(hour: hour, state: SlotState.groupOpen, session: session);
    }
    return HourSlot(hour: hour, state: SlotState.taken, session: session);
  }
}
