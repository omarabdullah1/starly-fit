import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/view_status.dart';
import '../../auth/data/models/app_user.dart';
import '../../clients/data/models/client.dart';
import '../data/models/hour_slot.dart';
import '../data/models/training_session.dart';

part 'member_booking_state.freezed.dart';

@freezed
abstract class MemberBookingState with _$MemberBookingState {
  const factory MemberBookingState({
    @Default(ViewStatus.initial) ViewStatus status,
    Client? client,
    AppUser? trainer,
    required DateTime selectedDay,
    @Default(<DateTime>[]) List<DateTime> days,
    @Default(<TrainingSession>[]) List<TrainingSession> sessions,
    @Default(<HourSlot>[]) List<HourSlot> slots,

    /// Hour currently being booked / cancelled.
    int? busyHour,
    String? message,
    @Default(false) bool messageIsError,
    String? error,
  }) = _MemberBookingState;
}
