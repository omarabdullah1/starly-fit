import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../auth/data/models/user_role.dart';
import '../../clients/data/models/client.dart';
import '../../clients/data/models/subscription_package.dart';
import '../data/models/app_request.dart';
import '../data/models/request_policy.dart';
import '../data/repositories/requests_repository.dart';
import 'requests_state.dart';

/// Approval inbox for any role.
class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(this._repository, {required AppUser viewer})
    : _viewer = viewer,
      super(const RequestsState(status: ViewStatus.loading)) {
    _sub = _repository.watchFor(viewer).listen(
      (r) {
        final first = state.status != ViewStatus.ready;
        emit(state.copyWith(status: ViewStatus.ready, requests: r));
        if (first && actionable.isEmpty && ongoing.isNotEmpty) {
          emit(state.copyWith(tab: 1));
        }
      },
      onError: (Object e) =>
          emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
    );
  }

  final RequestsRepository _repository;
  AppUser _viewer;
  StreamSubscription<dynamic>? _sub;

  void updateViewer(AppUser viewer) => _viewer = viewer;

  List<AppRequest> get actionable =>
      state.requests.where((r) => RequestPolicy.canAct(r, _viewer)).toList();

  List<AppRequest> get ongoing =>
      state.requests.where((r) => r.status.isPending && !RequestPolicy.canAct(r, _viewer)).toList();

  List<AppRequest> get history => state.requests.where((r) => !r.status.isPending).toList();

  List<AppRequest> get visible => switch (state.tab) {
    0 => actionable,
    1 => ongoing,
    _ => history,
  };

  void setTab(int tab) => emit(state.copyWith(tab: tab));

  Future<void> decide(
    AppRequest request, {
    required bool approve,
    AppUser? coverTrainer,
    int? packageSessions,
    double? packagePrice,
    int? discountPct,
    WorkSchedule? approvedSchedule,
    UserRole? approvedRole,
    String? note,
  }) async {
    emit(state.copyWith(busyId: request.id, message: null));
    final r = await _repository.decide(
      request: request,
      actor: _viewer,
      approve: approve,
      coverTrainer: coverTrainer,
      packageSessions: packageSessions,
      packagePrice: packagePrice,
      discountPct: discountPct,
      approvedSchedule: approvedSchedule,
      approvedRole: approvedRole,
      note: note,
    );
    _feedback(r, approve ? 'Approved' : 'Rejected');
  }

  Future<bool> submitJoinPayment({
    required AppRequest request,
    required PaymentMethod paymentMethod,
    Uint8List? receiptBytes,
  }) async {
    emit(state.copyWith(busyId: request.id, message: null));
    final r = await _repository.submitJoinPayment(
      request: request,
      actor: _viewer,
      paymentMethod: paymentMethod,
      receiptBytes: receiptBytes,
    );
    _feedback(r, 'Payment submitted · awaiting coach confirmation');
    return r.isSuccess;
  }

  Future<bool> createCoachJoin({
    required AppUser trainer,
    required Client client,
    required TrainingType trainingType,
    String? note,
  }) async {
    final r = await _repository.createCoachJoinRequest(
      trainer: trainer,
      client: client,
      actor: _viewer,
      trainingType: trainingType,
      note: note,
    );
    _feedback(r, 'Join request sent to ${trainer.name}');
    return r.isSuccess;
  }

  Future<void> convertInstaPayToCash(AppRequest request, {String? note}) async {
    emit(state.copyWith(busyId: request.id, message: null));
    final r = await _repository.convertInstaPayToCash(
      request: request,
      director: _viewer,
      note: note,
    );
    _feedback(r, 'Converted to Cash payment');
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

  Future<bool> createRenewal({
    required Client client,
    required int packageSessions,
    required double packagePrice,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
    Uint8List? receiptBytes,
    String? note,
  }) async {
    final r = await _repository.createRenewalRequest(
      client: client,
      actor: _viewer,
      packageSessions: packageSessions,
      packagePrice: packagePrice,
      paymentMethod: paymentMethod,
      trainerId: trainerId,
      trainerName: trainerName,
      receiptBytes: receiptBytes,
      note: note,
    );
    _feedback(r, 'Renewal request sent');
    return r.isSuccess;
  }

  Future<bool> createDiscountUnlock({Client? client, String? reason}) async {
    final r = await _repository.createDiscountUnlockRequest(
      trainer: _viewer,
      client: client,
      reason: reason,
    );
    _feedback(r, '15% discount request sent to Director');
    return r.isSuccess;
  }

  Future<bool> createClientTransfer({
    required Client client,
    required AppUser fromTrainer,
    required AppUser toTrainer,
    required bool permanent,
    String? fromDay,
    String? toDay,
    required String reason,
  }) async {
    final r = await _repository.createClientTransferRequest(
      client: client,
      fromTrainer: fromTrainer,
      toTrainer: toTrainer,
      actor: _viewer,
      permanent: permanent,
      fromDay: fromDay,
      toDay: toDay,
      reason: reason,
    );
    _feedback(r, 'Transfer request submitted');
    return r.isSuccess;
  }

  Future<bool> createScheduleChange({
    required WorkSchedule requested,
    required String reason,
  }) async {
    final r = await _repository.createScheduleChangeRequest(
      trainer: _viewer,
      requested: requested,
      reason: reason,
    );
    _feedback(r, 'Schedule change request sent');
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
