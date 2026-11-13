import 'package:equatable/equatable.dart';

import '../../../clients/data/models/client.dart';
import 'training_session.dart';

/// Availability of one hour from the point of view of a specific member.
enum SlotState {
  /// Nobody booked this hour.
  free,

  /// Group slot with remaining spots the member can join.
  groupOpen,

  /// The member already holds a spot in this hour.
  mine,

  /// Locked: 1:1 booked by someone else, or full group.
  taken,

  /// Hour already passed.
  past,

  /// Not bookable directly; trainer is off (requires approval request).
  offDay,

  /// The member has an off-day request in progress for this hour.
  requested,
}

class HourSlot extends Equatable {
  const HourSlot({required this.hour, required this.state, this.session});

  final int hour;
  final SlotState state;
  final TrainingSession? session;

  int get booked => session?.clientIds.length ?? 0;
  int get capacity => session?.capacity ?? 0;
  TrainingType? get type => session?.type;

  bool get canBook => state == SlotState.free || state == SlotState.groupOpen;

  /// The member's spot is with another trainer (off-day cover).
  bool isCover(String ownTrainerId) => session != null && session!.trainerId != ownTrainerId;

  @override
  List<Object?> get props => [hour, state, session];
}
