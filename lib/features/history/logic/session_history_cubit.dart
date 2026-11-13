import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../booking/data/models/training_session.dart';
import '../../booking/data/repositories/booking_repository.dart';
import '../../team/data/repositories/team_repository.dart';
import '../data/models/session_stats.dart';
import 'session_history_state.dart';

/// Sessions history for a trainer, a member, or a whole branch.
class SessionHistoryCubit extends Cubit<SessionHistoryState> {
  SessionHistoryCubit({
    required BookingRepository booking,
    required TeamRepository team,
    required this.scope,
    this.targetId,
    String? branchId,
    bool canSwitchBranch = false,
  }) : _booking = booking,
       _team = team,
       super(SessionHistoryState(status: ViewStatus.loading, branchId: branchId)) {
    switch (scope) {
      case HistoryScope.trainer:
        _listen(_booking.watchTrainerSessions(targetId!));
      case HistoryScope.member:
        _listen(_booking.watchClientSessions(targetId!));
      case HistoryScope.branch:
        if (canSwitchBranch) {
          _team.fetchBranches().then((b) {
            if (!isClosed) emit(state.copyWith(branches: b));
          });
        }
        loadBranch();
    }
  }

  final HistoryScope scope;

  /// Trainer uid or client id (null for branch scope).
  final String? targetId;

  final BookingRepository _booking;
  final TeamRepository _team;
  StreamSubscription<List<TrainingSession>>? _sub;

  void _listen(Stream<List<TrainingSession>> stream) {
    _sub = stream.listen(
      (s) => emit(state.copyWith(status: ViewStatus.ready, sessions: s)),
      onError: (Object e) =>
          emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
    );
  }

  /// Branch scope fetches only the selected period.
  Future<void> loadBranch() async {
    emit(state.copyWith(status: ViewStatus.loading, error: null));
    final range = state.period.range() ?? ('2000-01-01', '2100-12-31');
    final r = await guard(() async {
      final results = await Future.wait([
        _booking.fetchBranchRange(state.branchId, range.$1, range.$2),
        _team.fetchCrew(branchId: state.branchId),
      ]);
      return results;
    });
    if (isClosed) return;
    r.when(
      success: (results) {
        final crew = results[1] as List<AppUser>;
        emit(
          state.copyWith(
            status: ViewStatus.ready,
            sessions: results[0] as List<TrainingSession>,
            trainerNames: {
              for (final u in crew)
                if (u.role.isTrainer) u.uid: u.name,
            },
          ),
        );
      },
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }

  void setPeriod(StatsPeriod period) {
    emit(state.copyWith(period: period));
    if (scope == HistoryScope.branch) loadBranch();
  }

  void setBranch(String? branchId) {
    emit(state.copyWith(branchId: branchId));
    loadBranch();
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
