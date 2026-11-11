import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../data/models/app_request.dart';

part 'requests_state.freezed.dart';

@freezed
abstract class RequestsState with _$RequestsState {
  const factory RequestsState({
    @Default(ViewStatus.initial) ViewStatus status,
    @Default(<AppRequest>[]) List<AppRequest> requests,

    /// 0 = needs my action, 1 = mine, 2 = history / all.
    @Default(0) int tab,
    String? busyId,
    String? message,
    @Default(false) bool messageIsError,
    String? error,
  }) = _RequestsState;
}
