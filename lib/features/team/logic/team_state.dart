import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/branch.dart';

part 'team_state.freezed.dart';

@freezed
abstract class TeamState with _$TeamState {
  const TeamState._();

  const factory TeamState({
    @Default(ViewStatus.initial) ViewStatus status,
    @Default(<AppUser>[]) List<AppUser> crew,
    @Default(<Branch>[]) List<Branch> branches,

    /// Director filter (null = all branches).
    String? branchFilter,
    @Default(false) bool submitting,
    String? message,
    @Default(false) bool messageIsError,
    String? error,
  }) = _TeamState;

  List<AppUser> get visibleCrew =>
      branchFilter == null ? crew : crew.where((u) => u.branchId == branchFilter).toList();

  List<AppUser> trainersOf(String? branchId) =>
      crew.where((u) => u.role.isTrainer && (branchId == null || u.branchId == branchId)).toList();

  String branchName(String? id) {
    for (final b in branches) {
      if (b.id == id) return b.name;
    }
    return '-';
  }
}
