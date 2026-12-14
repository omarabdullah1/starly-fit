import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/session/session_store.dart';
import '../../../core/utils/view_status.dart';
import '../../clients/data/models/client.dart';
import '../data/models/app_user.dart';
import '../data/models/user_role.dart';
import '../data/repositories/auth_repository.dart';
import 'auth_state.dart';

/// Drives crew / member login, QR self-registration, session restore and logout.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository, this._session) : super(const AuthState());

  final AuthRepository _repository;
  final SessionStore _session;

  Future<void> restore() async {
    emit(state.copyWith(status: ViewStatus.loading));
    final user = await _repository.restoreSession();
    if (user == null) {
      _session.clear();
      emit(state.copyWith(status: ViewStatus.ready, user: null));
      return;
    }
    _bind(user);
  }

  Future<void> signInCrew({required String email, required String password}) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    final result = await _repository.signInCrew(email: email, password: password);
    result.when(
      success: _bind,
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }

  Future<void> signInMember({required String phone, required String password}) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    final result = await _repository.signInMember(phone: phone, password: password);
    result.when(
      success: _bind,
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }

  Future<void> registerMemberViaQr({
    required String trainerId,
    required String branchId,
    required String name,
    required String phone,
    required String password,
    required Gender gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? goal,
    TrainingType trainingType = TrainingType.oneToOne,
  }) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    final result = await _repository.registerMemberViaQr(
      trainerId: trainerId,
      branchId: branchId,
      name: name,
      phone: phone,
      password: password,
      gender: gender,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      goal: goal,
      trainingType: trainingType,
    );
    result.when(
      success: _bind,
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }

  Future<String?> registerCoachViaQr({
    required String branchId,
    required String inviterId,
    required String name,
    required String identifier,
    required String password,
    required Gender gender,
    String? phone,
    required WorkSchedule schedule,
  }) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    final result = await _repository.registerCoachViaQr(
      branchId: branchId,
      inviterId: inviterId,
      name: name,
      identifier: identifier,
      password: password,
      gender: gender,
      phone: phone,
      schedule: schedule,
    );
    return result.when(
      success: (_) {
        emit(state.copyWith(status: ViewStatus.ready, error: null));
        return null;
      },
      failure: (e) {
        emit(state.copyWith(status: ViewStatus.failure, error: e));
        return e;
      },
    );
  }

  Future<String?> resetPassword(String email) async {
    final r = await _repository.sendPasswordReset(email);
    return r.when(success: (_) => null, failure: (e) => e);
  }

  void _bind(AppUser user) {
    _session.bind(user, _repository.watchProfile(user.uid));
    emit(state.copyWith(status: ViewStatus.success, user: user));
  }

  Future<void> logout() async {
    await _repository.signOut();
    _session.clear();
    emit(const AuthState(status: ViewStatus.ready));
  }
}
