import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/date_x.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/stream_x.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../clients/data/models/client.dart';
import '../../clients/data/repositories/clients_repository.dart';
import '../../requests/data/models/app_request.dart';
import '../../requests/data/repositories/requests_repository.dart';
import '../../team/data/repositories/team_repository.dart';
import '../data/models/slot_planner.dart';
import '../data/models/training_session.dart';
import '../data/repositories/booking_repository.dart';
import 'member_booking_state.dart';

/// Member calendar: subscribed coach's next 14 days as hour slots.
class MemberBookingCubit extends Cubit<MemberBookingState> {
  MemberBookingCubit({
    required BookingRepository booking,
    required RequestsRepository requests,
    required TeamRepository team,
    required ClientsRepository clients,
    required AppUser member,
  }) : _booking = booking,
       _requests = requests,
       _team = team,
       _member = member,
       super(
         MemberBookingState(
           status: ViewStatus.loading,
           selectedDay: DateX.today(),
           days: List.generate(horizonDays, (i) => DateX.today().add(Duration(days: i))),
         ),
       ) {
    final clientId = member.clientId;
    if (clientId == null) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Member record missing'));
      return;
    }
    _subs.add(
      clients.watchClient(clientId).listen((c) {
        final oldIds = state.client?.allTrainerIds ?? const <String>[];
        final newIds = c?.allTrainerIds ?? const <String>[];
        final trainersChanged = !listEquals(oldIds, newIds);
        emit(state.copyWith(client: c));
        if (c != null && (trainersChanged || _trainersSub == null)) {
          _watchTrainers(newIds);
        }
      }, onError: _onError),
    );
    // Spots the member holds with any trainer (incl. off-day covers).
    _subs.add(
      booking.watchClientSessions(clientId).listen((s) {
        emit(state.copyWith(mySessions: s));
        _replan();
      }, onError: (_) {}),
    );
    // Off-day requests in progress, shown as "requested" hours.
    _subs.add(
      requests.watchFor(member).listen((r) {
        emit(
          state.copyWith(
            pendingRequests: r
                .where((x) => x.type == RequestType.offDayBooking && x.status.isPending)
                .toList(),
          ),
        );
        _replan();
      }, onError: (_) {}),
    );
  }

  static const horizonDays = 14;

  final BookingRepository _booking;
  final RequestsRepository _requests;
  final TeamRepository _team;
  final AppUser _member;
  final _subs = <StreamSubscription<dynamic>>[];
  StreamSubscription<dynamic>? _trainersSub;
  StreamSubscription<dynamic>? _sessionsSub;
  String? _activeTrainerId;

  void _onError(Object e) =>
      emit(state.copyWith(status: ViewStatus.failure, error: readableError(e)));

  void _watchTrainers(List<String> ids) {
    _trainersSub?.cancel();
    if (ids.isEmpty) {
      _sessionsSub?.cancel();
      _activeTrainerId = null;
      emit(
        state.copyWith(
          status: ViewStatus.ready,
          trainers: const [],
          trainer: null,
          sessions: const [],
          slots: const [],
        ),
      );
      return;
    }
    _trainersSub = StreamX.combineAll<AppUser>([
      for (final id in ids)
        _team.watchUser(id).map((t) => t == null ? const <AppUser>[] : <AppUser>[t]),
    ]).listen((lists) {
      final resolved = lists.expand((l) => l).toList();
      final selectedId = resolved.any((t) => t.uid == _activeTrainerId)
          ? _activeTrainerId
          : resolved.firstOrNull?.uid;
      final selected = resolved.where((t) => t.uid == selectedId).firstOrNull;
      emit(state.copyWith(trainers: resolved, trainer: selected, status: ViewStatus.ready));
      if (selected != null && selected.uid != _activeTrainerId) {
        _watchTrainerSessions(selected.uid);
      } else {
        _replan();
      }
    }, onError: _onError);
  }

  void _watchTrainerSessions(String trainerId) {
    _activeTrainerId = trainerId;
    _sessionsSub?.cancel();
    _sessionsSub = _booking
        .watchTrainerRange(trainerId, DateX.dayKey(state.days.first), DateX.dayKey(state.days.last))
        .listen((s) {
          emit(state.copyWith(sessions: s));
          _replan();
        }, onError: _onError);
  }

  void selectTrainer(String trainerId) {
    final target = state.trainers.where((t) => t.uid == trainerId).firstOrNull;
    if (target == null || target.uid == _activeTrainerId) return;
    emit(state.copyWith(trainer: target, sessions: const []));
    _watchTrainerSessions(target.uid);
  }

  void _replan() {
    final trainer = state.trainer;
    final client = state.client;
    if (trainer == null || client == null) return;
    emit(
      state.copyWith(
        status: ViewStatus.ready,
        slots: SlotPlanner.plan(
          trainer: trainer,
          day: state.selectedDay,
          sessions: state.sessions,
          clientId: client.id,
          mySessions: state.mySessions,
          requestedHours: {
            for (final r in state.pendingRequests)
              if (r.dayKey == DateX.dayKey(state.selectedDay) && r.hour != null) r.hour!,
          },
        ),
      ),
    );
  }

  void selectDay(DateTime day) {
    emit(state.copyWith(selectedDay: DateX.dateOnly(day)));
    _replan();
  }

  bool get selectedIsOffDay {
    final t = state.trainer;
    if (t == null) return false;
    return t.isOffOn(state.selectedDay, DateX.dayKey(state.selectedDay));
  }

  Future<void> book(int hour, TrainingType type) async {
    final trainer = state.trainer;
    final client = state.client;
    if (trainer == null || client == null) return;
    emit(state.copyWith(busyHour: hour, message: null));
    final r = await _booking.book(
      trainer: trainer,
      client: client,
      dayKey: DateX.dayKey(state.selectedDay),
      hour: hour,
      type: type,
    );
    _feedback(r, 'Booked ${DateX.hourLabel(hour)} · ${DateX.short(state.selectedDay)}');
  }

  Future<void> cancel(TrainingSession session) async {
    final client = state.client;
    if (client == null) return;
    emit(state.copyWith(busyHour: session.hour, message: null));
    final r = await _booking.cancel(session, client.id);
    _feedback(r, 'Booking cancelled');
  }

  Future<void> requestOffDay(int hour, TrainingType type, String? note) async {
    final trainer = state.trainer;
    final client = state.client;
    if (trainer == null || client == null) return;
    emit(state.copyWith(busyHour: hour, message: null));
    final r = await _requests.createOffDayRequest(
      trainer: trainer,
      client: client,
      actor: _member,
      dayKey: DateX.dayKey(state.selectedDay),
      hour: hour,
      type: type,
      note: note,
    );
    _feedback(r, 'Request sent to ${trainer.firstName}');
  }

  void _feedback(Result<void> r, String ok) {
    r.when(
      success: (_) => emit(state.copyWith(busyHour: null, message: ok, messageIsError: false)),
      failure: (e) => emit(state.copyWith(busyHour: null, message: e, messageIsError: true)),
    );
  }

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() async {
    await _trainersSub?.cancel();
    await _sessionsSub?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
