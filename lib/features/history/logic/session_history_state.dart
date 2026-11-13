import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../booking/data/models/training_session.dart';
import '../../team/data/models/branch.dart';
import '../data/models/session_stats.dart';

part 'session_history_state.freezed.dart';

/// Whose history is shown.
enum HistoryScope { trainer, member, branch }

@freezed
abstract class SessionHistoryState with _$SessionHistoryState {
  const factory SessionHistoryState({
    @Default(ViewStatus.initial) ViewStatus status,
    @Default(StatsPeriod.month) StatsPeriod period,
    @Default(<TrainingSession>[]) List<TrainingSession> sessions,

    /// Branch scope: trainer uid -> name (includes trainers without sessions).
    @Default(<String, String>{}) Map<String, String> trainerNames,

    /// Branch scope (director): selected branch, null = all branches.
    String? branchId,
    @Default(<Branch>[]) List<Branch> branches,
    String? error,
  }) = _SessionHistoryState;
}
