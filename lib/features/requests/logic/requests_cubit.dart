import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/app_request.dart';
import '../data/models/request_policy.dart';
import '../data/repositories/requests_repository.dart';
import 'requests_state.dart';

/// Approval inbox for any role.
class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(this._repository, {required AppUser viewer})
    : _viewer = viewer,
      super(const RequestsState(status: ViewStatus.loading)) {
    _sub = _repository
        .watchFor(viewer)
        .listen(
          (r) => emit(state.copyWith(status: ViewStatus.ready, requests: r)),
          onError: (Object e) =>
              emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
        );
  }

  final RequestsRepository _repository;
  AppUser _viewer;
  StreamSubscription<dynamic>? _sub;

  /// Keep permissions fresh when the profile changes.
  void updateViewer(AppUser viewer) => _viewer = viewer;

  List<AppRequest> get actionable =>
      state.requests.where((r) => RequestPolicy.canAct(r, _viewer)).toList();

  List<AppRequest> get mine => state.requests.where((r) => r.createdById == _viewer.uid).toList();

  List<AppRequest> get visible => switch (state.tab) {
    0 => actionable,
    1 => mine,
    _ => state.requests,
  };

  void setTab(int tab) => emit(state.copyWith(tab: tab));

  Future<void> decide(
    AppRequest request, {
    required bool approve,
    AppUser? coverTrainer,
    String? note,
  }) async {
    emit(state.copyWith(busyId: request.id, message: null));
    final r = await _repository.decide(
      request: request,
      actor: _viewer,
      approve: approve,
      coverTrainer: coverTrainer,
      note: note,
    );
    _feedback(r, approve ? 'Approved' : 'Rejected');
  }

  Future<void> cancel(AppRequest request) async {
    emit(state.copyWith(busyId: request.id, message: null));
    _feedback(await _repository.cancel(request, _viewer), 'Request cancelled');
  }

  Future<bool> createLeave({
    required String fromDay,
    required String toDay,
    String? reason,
    AppUser? breakApprover,
  }) async {
    final r = await _repository.createLeaveRequest(
      actor: _viewer,
      fromDay: fromDay,
      toDay: toDay,
      reason: reason,
      breakApprover: breakApprover,
    );
    _feedback(r, 'Leave request sent');
    return r.isSuccess;
  }

  void _feedback(Result<void> r, String ok) => r.when(
    success: (_) => emit(state.copyWith(busyId: null, message: ok, messageIsError: false)),
    failure: (e) => emit(state.copyWith(busyId: null, message: e, messageIsError: true)),
  );

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
