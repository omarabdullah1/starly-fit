import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../auth/data/models/user_role.dart';
import '../data/models/branch.dart';
import '../data/repositories/team_repository.dart';
import 'team_state.dart';

/// Crew & branch management (manager: own branch, director: everything).
class TeamCubit extends Cubit<TeamState> {
  TeamCubit(this._repository, {required AppUser viewer})
    : _viewer = viewer,
      super(const TeamState(status: ViewStatus.loading)) {
    final crewStream = viewer.role.isDirector
        ? _repository.watchAllCrew()
        : _repository.watchBranchCrew(viewer.branchId ?? '-');
    _subs.add(
      crewStream.listen(
        (c) => emit(state.copyWith(status: ViewStatus.ready, crew: c)),
        onError: (Object e) =>
            emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
      ),
    );
    _subs.add(
      _repository.watchBranches().listen((b) => emit(state.copyWith(branches: b)), onError: (_) {}),
    );
  }

  final TeamRepository _repository;
  AppUser _viewer;
  final _subs = <StreamSubscription<dynamic>>[];

  void updateViewer(AppUser viewer) => _viewer = viewer;

  void filterBranch(String? id) => emit(state.copyWith(branchFilter: id));

  Future<bool> createCrew({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required Gender gender,
    String? phone,
    String? branchId,
  }) async {
    emit(state.copyWith(submitting: true, message: null));
    final r = await _repository.createCrew(
      actor: _viewer,
      name: name,
      email: email,
      password: password,
      role: role,
      gender: gender,
      phone: phone,
      branchId: branchId,
    );
    return _feedback(r, '${role.label} account created');
  }

  Future<bool> saveUser(AppUser user, {String ok = 'Saved'}) async {
    emit(state.copyWith(submitting: true, message: null));
    return _feedback(await _repository.updateUser(user), ok);
  }

  Future<bool> transfer(AppUser user, Branch to) async {
    emit(state.copyWith(submitting: true, message: null));
    return _feedback(
      await _repository.transfer(actor: _viewer, user: user, toBranch: to),
      '${user.firstName} moved to ${to.name}',
    );
  }

  Future<bool> saveBranch(Branch branch) async {
    emit(state.copyWith(submitting: true, message: null));
    return _feedback(await _repository.saveBranch(branch), 'Branch saved');
  }

  bool _feedback(Result<dynamic> r, String ok) => r.when(
    success: (_) {
      emit(state.copyWith(submitting: false, message: ok, messageIsError: false));
      return true;
    },
    failure: (e) {
      emit(state.copyWith(submitting: false, message: e, messageIsError: true));
      return false;
    },
  );

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
