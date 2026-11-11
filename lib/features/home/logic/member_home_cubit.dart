import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../booking/data/repositories/booking_repository.dart';
import '../../clients/data/repositories/clients_repository.dart';
import '../../team/data/repositories/team_repository.dart';
import 'member_home_state.dart';

/// Member lobby data: profile, coach, sessions and progress history.
class MemberHomeCubit extends Cubit<MemberHomeState> {
  MemberHomeCubit({
    required ClientsRepository clients,
    required BookingRepository booking,
    required TeamRepository team,
    required AppUser member,
  }) : _team = team,
       super(const MemberHomeState(status: ViewStatus.loading)) {
    final id = member.clientId;
    if (id == null) {
      emit(state.copyWith(status: ViewStatus.failure, error: 'Member record missing'));
      return;
    }
    _subs.addAll([
      clients.watchClient(id).listen((c) {
        final changed = c?.trainerId != state.client?.trainerId;
        emit(state.copyWith(client: c, status: ViewStatus.ready));
        if (c != null && changed) _watchTrainer(c.trainerId);
      }, onError: _onError),
      booking
          .watchClientSessions(id)
          .listen((s) => emit(state.copyWith(sessions: s)), onError: _onError),
      clients.watchMetrics(id).listen((m) => emit(state.copyWith(metrics: m)), onError: _onError),
    ]);
  }

  final TeamRepository _team;
  final _subs = <StreamSubscription<dynamic>>[];
  StreamSubscription<dynamic>? _trainerSub;

  void _onError(Object e) =>
      emit(state.copyWith(status: ViewStatus.failure, error: readableError(e)));

  void _watchTrainer(String id) {
    _trainerSub?.cancel();
    _trainerSub = _team
        .watchUser(id)
        .listen((t) => emit(state.copyWith(trainer: t)), onError: (_) {});
  }

  @override
  Future<void> close() async {
    await _trainerSub?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
