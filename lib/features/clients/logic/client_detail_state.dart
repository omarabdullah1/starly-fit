import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../data/models/body_metric.dart';
import '../data/models/client.dart';
import '../data/models/client_note.dart';

part 'client_detail_state.freezed.dart';

@freezed
abstract class ClientDetailState with _$ClientDetailState {
  const factory ClientDetailState({
    @Default(ViewStatus.initial) ViewStatus status,
    Client? client,
    @Default(<BodyMetric>[]) List<BodyMetric> metrics,
    @Default(<ClientNote>[]) List<ClientNote> notes,

    /// Revealed PIN (crew only).
    String? pin,
    @Default(false) bool pinBusy,
    String? error,

    /// One-shot feedback message for snackbars.
    String? message,
  }) = _ClientDetailState;
}
