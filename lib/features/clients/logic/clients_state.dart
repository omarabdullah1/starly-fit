import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../data/models/client.dart';

part 'clients_state.freezed.dart';

@freezed
abstract class ClientsState with _$ClientsState {
  const ClientsState._();

  const factory ClientsState({
    @Default(ViewStatus.initial) ViewStatus status,
    @Default(<Client>[]) List<Client> clients,
    @Default('') String query,

    /// null = all, otherwise filter by training type.
    TrainingType? typeFilter,
    String? error,
  }) = _ClientsState;

  List<Client> get visible {
    final q = query.trim().toLowerCase();
    return clients.where((c) {
      if (typeFilter != null && c.trainingType != typeFilter) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) || c.phone.contains(q);
    }).toList();
  }
}
