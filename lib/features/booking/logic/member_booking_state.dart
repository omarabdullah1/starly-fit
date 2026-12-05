import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../clients/data/models/client.dart';
import '../../requests/data/models/app_request.dart';
import '../data/models/hour_slot.dart';
import '../data/models/training_session.dart';

part 'member_booking_state.freezed.dart';

@freezed
abstract class MemberBookingState with _$MemberBookingState {
  const factory MemberBookingState({
    @Default(ViewStatus.initial) ViewStatus status,
    Client? client,
    AppUser? trainer,
    @Default(<AppUser>[]) List<AppUser> trainers,
    required DateTime selectedDay,
    @Default(<DateTime>[]) List<DateTime> days,
    @Default(<TrainingSession>[]) List<TrainingSession> sessions,

    /// Every session the member holds a spot in (any trainer).
    @Default(<TrainingSession>[]) List<TrainingSession> mySessions,

    /// Off-day requests still in progress.
    @Default(<AppRequest>[]) List<AppRequest> pendingRequests,
    @Default(<HourSlot>[]) List<HourSlot> slots,

    /// Hour currently being booked / cancelled.
    int? busyHour,
    String? message,
    @Default(false) bool messageIsError,
    String? error,
  }) = _MemberBookingState;
}
