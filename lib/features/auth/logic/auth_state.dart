import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../data/models/app_user.dart';

part 'auth_state.freezed.dart';

@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    @Default(ViewStatus.initial) ViewStatus status,
    AppUser? user,
    String? error,
  }) = _AuthState;
}
