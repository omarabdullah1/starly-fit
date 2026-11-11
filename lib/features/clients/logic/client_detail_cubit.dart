import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/client_note.dart';
import '../data/repositories/clients_repository.dart';
import 'client_detail_state.dart';

/// Live member profile: data, InBody history, coach notes and PIN.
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

  Future<void> revealPin() async {
    emit(state.copyWith(pinBusy: true));
    final pin = await _repository.readPin(_clientId);
    emit(state.copyWith(pinBusy: false, pin: pin));
  }

  void hidePin() => emit(state.copyWith(pin: null));

  Future<void> generatePin() async {
    final client = state.client;
    if (client == null) return;
    emit(state.copyWith(pinBusy: true, message: null));
    final r = await _repository.generatePin(client);
    r.when(
      success: (pin) => emit(
        state.copyWith(
          pinBusy: false,
          pin: pin,
          message: client.hasPin ? 'New PIN generated' : 'Member login created',
        ),
      ),
      failure: (e) => emit(state.copyWith(pinBusy: false, message: e)),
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
      success: (_) => emit(state.copyWith(message: 'Note saved')),
      failure: (e) => emit(state.copyWith(message: e)),
    );
  }

  Future<void> deleteNote(String id) async {
    final r = await _repository.deleteNote(_clientId, id);
    r.when(
      success: (_) {},
      failure: (e) => emit(state.copyWith(message: e)),
    );
  }

  Future<void> deleteMetric(String id) async {
    final r = await _repository.deleteMetric(_clientId, id);
    r.when(
      success: (_) => emit(state.copyWith(message: 'Entry deleted')),
      failure: (e) => emit(state.copyWith(message: e)),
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
