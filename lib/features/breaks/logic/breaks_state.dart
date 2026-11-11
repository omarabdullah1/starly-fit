import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../data/models/break_record.dart';

part 'breaks_state.freezed.dart';

@freezed
abstract class BreaksState with _$BreaksState {
  const BreaksState._();

  const factory BreaksState({
    @Default(ViewStatus.initial) ViewStatus status,

    /// The viewer's own breaks today (trainers).
    @Default(<BreakRecord>[]) List<BreakRecord> mine,

    /// Branch breaks today (approvers).
    @Default(<BreakRecord>[]) List<BreakRecord> branch,
    @Default(<BreakDelegation>[]) List<BreakDelegation> delegations,

    /// Branch trainers (for counters / delegate picker).
    @Default(<AppUser>[]) List<AppUser> trainers,
    String? busyId,
    String? message,
    @Default(false) bool messageIsError,
  }) = _BreaksState;

  BreakRecord? get myOpen {
    for (final b in mine) {
      if (b.status == BreakStatus.pending || b.status == BreakStatus.active) {
        return b;
      }
    }
    return null;
  }

  int get myTaken =>
      mine.where((b) => b.status == BreakStatus.completed || b.status == BreakStatus.active).length;

  int get myUsedMinutes => mine.fold(0, (acc, b) => acc + b.usedMinutes);

  List<BreakRecord> get pendingApprovals =>
      branch.where((b) => b.status == BreakStatus.pending).toList();

  List<BreakRecord> get activeNow => branch.where((b) => b.status == BreakStatus.active).toList();

  int takenBy(String trainerId) => branch
      .where(
        (b) =>
            b.trainerId == trainerId &&
            (b.status == BreakStatus.completed || b.status == BreakStatus.active),
      )
      .length;

  int minutesBy(String trainerId) =>
      branch.where((b) => b.trainerId == trainerId).fold(0, (acc, b) => acc + b.usedMinutes);
}
