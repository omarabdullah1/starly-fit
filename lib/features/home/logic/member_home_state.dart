import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../booking/data/models/training_session.dart';
import '../../clients/data/models/body_metric.dart';
import '../../clients/data/models/client.dart';

part 'member_home_state.freezed.dart';

@freezed
abstract class MemberHomeState with _$MemberHomeState {
  const MemberHomeState._();

  const factory MemberHomeState({
    @Default(ViewStatus.initial) ViewStatus status,
    Client? client,
    AppUser? trainer,
    @Default(<AppUser>[]) List<AppUser> trainers,
    @Default(<TrainingSession>[]) List<TrainingSession> sessions,
    @Default(<BodyMetric>[]) List<BodyMetric> metrics,
    String? error,
  }) = _MemberHomeState;

  List<TrainingSession> get upcoming {
    final now = DateTime.now();
    return sessions
        .where(
          (s) =>
              s.isActive &&
              (s.status == SessionStatus.booked || s.status == SessionStatus.pending) &&
              s.startAt.add(const Duration(hours: 1)).isAfter(now),
        )
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  List<TrainingSession> get past {
    final now = DateTime.now();
    return sessions.where((s) => s.startAt.isBefore(now)).toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
  }

  /// Consecutive weeks (ending this or last week) with at least one session.
  int get weekStreak {
    final weeks = sessions.where((s) => s.status == SessionStatus.completed).map((s) {
      final d = s.startAt;
      final monday = DateTime(d.year, d.month, d.day - (d.weekday - 1));
      return monday.millisecondsSinceEpoch;
    }).toSet();
    if (weeks.isEmpty) return 0;
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    if (!weeks.contains(cursor.millisecondsSinceEpoch)) {
      cursor = cursor.subtract(const Duration(days: 7));
    }
    var streak = 0;
    while (weeks.contains(cursor.millisecondsSinceEpoch)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 7));
    }
    return streak;
  }

  int get sessionsThisWeek {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    return sessions
        .where(
          (s) =>
              s.isActive &&
              !s.startAt.isBefore(monday) &&
              s.startAt.isBefore(monday.add(const Duration(days: 7))),
        )
        .length;
  }
}
