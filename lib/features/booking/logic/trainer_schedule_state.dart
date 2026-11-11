import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/date_x.dart';
import '../../../core/utils/view_status.dart';
import '../data/models/training_session.dart';

part 'trainer_schedule_state.freezed.dart';

@freezed
abstract class TrainerScheduleState with _$TrainerScheduleState {
  const TrainerScheduleState._();

  const factory TrainerScheduleState({
    @Default(ViewStatus.initial) ViewStatus status,
    required DateTime selectedDay,
    @Default(<DateTime>[]) List<DateTime> days,
    @Default(<TrainingSession>[]) List<TrainingSession> sessions,
    String? busySessionId,
    String? message,
    String? error,
  }) = _TrainerScheduleState;

  List<TrainingSession> get daySessions {
    final key = DateX.dayKey(selectedDay);
    return sessions.where((s) => s.dayKey == key && s.isActive).toList()
      ..sort((a, b) => a.hour.compareTo(b.hour));
  }

  int sessionsOn(DateTime d) {
    final key = DateX.dayKey(d);
    return sessions.where((s) => s.dayKey == key && s.isActive).length;
  }
}
