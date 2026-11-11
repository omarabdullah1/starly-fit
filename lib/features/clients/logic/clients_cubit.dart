import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/result.dart';
import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../auth/data/models/user_role.dart';
import '../data/models/client.dart';
import '../data/repositories/clients_repository.dart';
import 'clients_state.dart';

/// Member list scoped by role: a trainer sees own members, assistants /
/// managers their branch, the director everyone.
class ClientsCubit extends Cubit<ClientsState> {
  ClientsCubit(this._repository, {required AppUser viewer}) : super(const ClientsState()) {
    _watch(viewer);
  }

  final ClientsRepository _repository;
  StreamSubscription<List<Client>>? _sub;

  void _watch(AppUser viewer) {
    emit(state.copyWith(status: ViewStatus.loading));
    final stream = switch (viewer.role) {
      UserRole.trainer => _repository.watchTrainerClients(viewer.uid),
      UserRole.fitnessDirector => _repository.watchAllClients(),
      _ => _repository.watchBranchClients(viewer.branchId ?? '-'),
    };
    _sub = stream.listen(
      (clients) => emit(state.copyWith(status: ViewStatus.ready, clients: clients)),
      onError: (Object e) =>
          emit(state.copyWith(status: ViewStatus.failure, error: readableError(e))),
    );
  }

  void search(String query) => emit(state.copyWith(query: query));

  void filter(TrainingType? type) => emit(state.copyWith(typeFilter: type));

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
