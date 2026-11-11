import '../../../../core/utils/date_x.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import 'hour_slot.dart';
import 'training_session.dart';

/// Pure booking rules: turns a trainer schedule + sessions into hour slots
/// from one member's perspective.
abstract final class SlotPlanner {
  static List<HourSlot> plan({
    required AppUser trainer,
    required DateTime day,
    required List<TrainingSession> sessions,
    required String clientId,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final dayKey = DateX.dayKey(day);
    final off = trainer.isOffOn(day, dayKey);
    final byHour = {
      for (final s in sessions)
        if (s.dayKey == dayKey && s.isActive) s.hour: s,
    };

    return [
      for (final hour in trainer.schedule.hours)
        _slot(
          hour: hour,
          start: DateTime(day.year, day.month, day.day, hour),
          session: byHour[hour],
          clientId: clientId,
          off: off,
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
    required DateTime now,
  }) {
    final mine = session?.clientIds.contains(clientId) ?? false;
    if (mine) return HourSlot(hour: hour, state: SlotState.mine, session: session);
    if (start.isBefore(now)) {
      return HourSlot(hour: hour, state: SlotState.past, session: session);
    }
    if (off) return HourSlot(hour: hour, state: SlotState.offDay, session: session);
    if (session == null) return HourSlot(hour: hour, state: SlotState.free);
    if (session.type == TrainingType.group && !session.isFull) {
      return HourSlot(hour: hour, state: SlotState.groupOpen, session: session);
    }
    return HourSlot(hour: hour, state: SlotState.taken, session: session);
  }
}
