import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/date_x.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../data/models/training_session.dart';
import '../data/repositories/booking_repository.dart';
import 'trainer_schedule_state.dart';

/// Trainer agenda: sessions around today, attendance and cancellations.
class TrainerScheduleCubit extends Cubit<TrainerScheduleState> {
  TrainerScheduleCubit(this._booking, {required String trainerId})
    : super(
        TrainerScheduleState(
          status: ViewStatus.loading,
          selectedDay: DateX.today(),
          days: List.generate(21, (i) => DateX.today().add(Duration(days: i - 3))),
        ),
      ) {
    _sub = _booking
        .watchTrainerRange(trainerId, DateX.dayKey(state.days.first), DateX.dayKey(state.days.last))
        .listen(
          (s) => emit(state.copyWith(status: ViewStatus.ready, sessions: s)),
          onError: (Object e) =>
              emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
        );
  }

  final BookingRepository _booking;
  StreamSubscription<dynamic>? _sub;

  void selectDay(DateTime d) => emit(state.copyWith(selectedDay: DateX.dateOnly(d)));

  Future<void> complete(TrainingSession session, List<String> attended) async {
    emit(state.copyWith(busySessionId: session.id, message: null));
    final r = await _booking.complete(session, attended);
    r.when(
      success: (_) => emit(
        state.copyWith(
          busySessionId: null,
          message: 'Session completed · +XP for ${attended.length} member(s)',
        ),
      ),
      failure: (e) => emit(state.copyWith(busySessionId: null, message: e)),
    );
  }

  Future<void> removeMember(TrainingSession session, String clientId) async {
    emit(state.copyWith(busySessionId: session.id, message: null));
    final r = await _booking.cancel(session, clientId);
    r.when(
      success: (_) => emit(state.copyWith(busySessionId: null, message: 'Member removed')),
      failure: (e) => emit(state.copyWith(busySessionId: null, message: e)),
    );
  }

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
