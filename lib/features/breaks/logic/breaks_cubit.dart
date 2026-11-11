import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/date_x.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../team/data/repositories/team_repository.dart';
import '../data/models/break_record.dart';
import '../data/repositories/breaks_repository.dart';
import 'breaks_state.dart';

/// Breaks for trainers ("raise hand") and approvers (assistant, manager or a
/// trainer delegated as break approver for today).
class BreaksCubit extends Cubit<BreaksState> {
  BreaksCubit(this._repository, this._team, {required AppUser viewer})
    : _viewer = viewer,
      super(const BreaksState(status: ViewStatus.loading)) {
    final today = DateX.dayKey(DateTime.now());
    final branchId = viewer.branchId ?? '-';

    if (viewer.role.isTrainer) {
      _subs.add(
        _repository
            .watchTrainerDay(viewer.uid, today)
            .listen((b) => emit(state.copyWith(mine: b, status: ViewStatus.ready))),
      );
      _subs.add(
        _repository.watchDelegationsFor(viewer.uid).listen((d) {
          emit(state.copyWith(delegations: d, status: ViewStatus.ready));
        }),
      );
    } else {
      _subs.add(
        _repository.watchDelegations(branchId).listen((d) => emit(state.copyWith(delegations: d))),
      );
    }
    // Everyone except pure trainers sees the branch board; trainers see it
    // only while delegated (filtered in [canApprove]).
    _subs.add(
      _repository
          .watchBranchDay(branchId, today)
          .listen((b) => emit(state.copyWith(branch: b, status: ViewStatus.ready))),
    );
    _subs.add(
      _team
          .watchBranchCrew(branchId)
          .listen(
            (crew) => emit(state.copyWith(trainers: crew.where((u) => u.role.isTrainer).toList())),
          ),
    );
    // Re-render running timers every 30s.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (state.myOpen?.status == BreakStatus.active || state.activeNow.isNotEmpty) {
        emit(state.copyWith(mine: [...state.mine], branch: [...state.branch]));
      }
    });
  }

  final BreaksRepository _repository;
  final TeamRepository _team;
  AppUser _viewer;
  final _subs = <StreamSubscription<dynamic>>[];
  Timer? _ticker;

  void updateViewer(AppUser viewer) => _viewer = viewer;

  /// Trainers approve only while an active delegation covers today.
  bool get canApprove {
    if (!_viewer.role.isTrainer) return true;
    final today = DateX.dayKey(DateTime.now());
    return state.delegations.any((d) => d.coversDay(today));
  }

  bool get canDelegate =>
      _viewer.role.isManager ||
      _viewer.role.isDirector ||
      (_viewer.role.isAssistant && _viewer.permissions.delegateBreakApprover);

  Future<void> raiseHand() =>
      _run(_repository.requestBreak(_viewer, state.mine), 'Break requested');

  Future<void> endBreak(BreakRecord b) => _run(_repository.end(b), 'Welcome back', id: b.id);

  Future<void> cancelRequest(BreakRecord b) =>
      _run(_repository.cancel(b), 'Request withdrawn', id: b.id);

  Future<void> approve(BreakRecord b) =>
      _run(_repository.approve(b, _viewer), '${b.trainerName} is on break', id: b.id);

  Future<void> reject(BreakRecord b) =>
      _run(_repository.reject(b, _viewer), 'Break rejected', id: b.id);

  Future<bool> delegate({
    required AppUser trainer,
    required String fromDay,
    required String toDay,
    String? reason,
  }) async {
    final r = await _repository.createDelegation(
      actor: _viewer,
      delegate: trainer,
      fromDay: fromDay,
      toDay: toDay,
      reason: reason,
    );
    _feedback(r, '${trainer.firstName} can approve breaks');
    return r.isSuccess;
  }

  Future<void> revoke(BreakDelegation d) =>
      _run(_repository.revokeDelegation(d.id), 'Delegation revoked', id: d.id);

  Future<void> _run(Future<Result<void>> op, String ok, {String? id}) async {
    emit(state.copyWith(busyId: id ?? 'self', message: null));
    _feedback(await op, ok);
  }

  void _feedback(Result<void> r, String ok) => r.when(
    success: (_) => emit(state.copyWith(busyId: null, message: ok, messageIsError: false)),
    failure: (e) => emit(state.copyWith(busyId: null, message: e, messageIsError: true)),
  );

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() async {
    _ticker?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
