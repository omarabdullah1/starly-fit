import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/client.dart';
import '../data/models/client_note.dart';
import '../data/models/subscription_package.dart';
import '../data/repositories/clients_repository.dart';
import 'client_detail_state.dart';

/// Live member profile: subscription activation, check-in, InBody history & coach notes.
class ClientDetailCubit extends Cubit<ClientDetailState> {
  ClientDetailCubit(this._repository, {required String clientId})
    : _clientId = clientId,
      super(const ClientDetailState(status: ViewStatus.loading)) {
    _subs.addAll([
      _repository
          .watchClient(clientId)
          .listen(
            (c) => emit(
              state.copyWith(
                client: c,
                status: c == null ? ViewStatus.failure : ViewStatus.ready,
                error: c == null ? 'Member not found' : null,
              ),
            ),
            onError: _onError,
          ),
      _repository
          .watchMetrics(clientId)
          .listen((m) => emit(state.copyWith(metrics: m)), onError: _onError),
      _repository
          .watchNotes(clientId)
          .listen((n) => emit(state.copyWith(notes: n)), onError: (_) {}),
    ]);
  }

  final ClientsRepository _repository;
  final String _clientId;
  final _subs = <StreamSubscription<dynamic>>[];

  void _onError(Object e) =>
      emit(state.copyWith(status: ViewStatus.failure, error: readableError(e)));

  Future<bool> activateSubscription({
    required AppUser actor,
    required int packageSessions,
    required TrainingType trainingType,
    required double packagePrice,
    required int discountPct,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
  }) async {
    final client = state.client;
    if (client == null) return false;
    emit(state.copyWith(actionBusy: true, message: null));
    final r = await _repository.activateSubscription(
      client: client,
      actor: actor,
      packageSessions: packageSessions,
      trainingType: trainingType,
      packagePrice: packagePrice,
      discountPct: discountPct,
      paymentMethod: paymentMethod,
      trainerId: trainerId,
      trainerName: trainerName,
    );
    r.when(
      success: (_) => emit(
        state.copyWith(
          actionBusy: false,
          message: 'Subscription activated ($packageSessions sessions)',
          messageIsError: false,
        ),
      ),
      failure: (e) => emit(state.copyWith(actionBusy: false, message: e, messageIsError: true)),
    );
    return r.isSuccess;
  }

  Future<void> checkInSession(AppUser actor, {String? trainerId}) async {
    final client = state.client;
    if (client == null) return;
    emit(state.copyWith(actionBusy: true, message: null));
    final r = await _repository.confirmSessionCheckIn(client, actor, trainerId: trainerId);
    r.when(
      success: (_) => emit(
        state.copyWith(
          actionBusy: false,
          message: 'Session confirmed (-1 session)',
          messageIsError: false,
        ),
      ),
      failure: (e) => emit(state.copyWith(actionBusy: false, message: e, messageIsError: true)),
    );
  }

  Future<void> addNote(
    String text,
    AppUser author, {
    String? sessionId,
    String? sessionLabel,
  }) async {
    if (text.trim().isEmpty) return;
    final r = await _repository.addNote(
      _clientId,
      ClientNote(
        id: '',
        text: text.trim(),
        authorId: author.uid,
        authorName: author.name,
        createdAt: DateTime.now(),
        sessionId: sessionId,
        sessionLabel: sessionLabel,
      ),
    );
    r.when(
      success: (_) => emit(state.copyWith(message: 'Note saved', messageIsError: false)),
      failure: (e) => emit(state.copyWith(message: e, messageIsError: true)),
    );
  }

  Future<void> deleteNote(String id) async {
    final r = await _repository.deleteNote(_clientId, id);
    r.when(
      success: (_) {},
      failure: (e) => emit(state.copyWith(message: e, messageIsError: true)),
    );
  }

  Future<void> deleteMetric(String id) async {
    final r = await _repository.deleteMetric(_clientId, id);
    r.when(
      success: (_) => emit(state.copyWith(message: 'Entry deleted', messageIsError: false)),
      failure: (e) => emit(state.copyWith(message: e, messageIsError: true)),
    );
  }

  void clearMessage() => emit(state.copyWith(message: null));

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}
