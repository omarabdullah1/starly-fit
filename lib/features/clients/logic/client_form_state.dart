import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';

part 'client_form_state.freezed.dart';

@freezed
abstract class ClientFormState with _$ClientFormState {
  const factory ClientFormState({
    @Default(ViewStatus.initial) ViewStatus status,
    String? savedId,
    String? error,
  }) = _ClientFormState;
}
