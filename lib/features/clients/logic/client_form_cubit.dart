import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/body_metric.dart';
import '../data/models/client.dart';
import '../data/repositories/clients_repository.dart';
import 'client_form_state.dart';

/// Create / edit a member and add / edit body-metric entries.
class ClientFormCubit extends Cubit<ClientFormState> {
  ClientFormCubit(this._repository) : super(const ClientFormState());

  final ClientsRepository _repository;

  Future<void> saveClient(Client client, AppUser actor, {required bool isNew}) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    if (isNew) {
      final r = await _repository.createClient(client, actor);
      r.when(
        success: (id) => emit(state.copyWith(status: ViewStatus.success, savedId: id)),
        failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
      );
    } else {
      final r = await _repository.updateClient(client);
      r.when(
        success: (_) => emit(state.copyWith(status: ViewStatus.success, savedId: client.id)),
        failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
      );
    }
  }

  Future<void> saveMetric(
    String clientId,
    BodyMetric metric,
    AppUser actor, {
    required bool isNew,
  }) async {
    emit(state.copyWith(status: ViewStatus.submitting, error: null));
    final r = await _repository.saveMetric(clientId, metric, actor, isNew: isNew);
    r.when(
      success: (_) => emit(state.copyWith(status: ViewStatus.success, savedId: clientId)),
      failure: (e) => emit(state.copyWith(status: ViewStatus.failure, error: e)),
    );
  }
}
