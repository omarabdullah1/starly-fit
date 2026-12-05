import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/date_x.dart';
import '../../../clients/data/models/client.dart';

enum SessionStatus {
  /// Held for an off-day request awaiting final approval (blocks the hour).
  pending('pending'),
  booked('booked'),
  completed('completed'),
  cancelled('cancelled');

  const SessionStatus(this.key);
  final String key;

  static SessionStatus fromKey(String? k) =>
      SessionStatus.values.firstWhere((s) => s.key == k, orElse: () => SessionStatus.booked);
}

/// One trainer hour slot in `public.sessions` (`{trainerId}_{yyyyMMdd}_{HH}`).
class TrainingSession extends Equatable {
  const TrainingSession({
    required this.id,
    required this.trainerId,
    required this.branchId,
    required this.dayKey,
    required this.hour,
    required this.type,
    this.trainerName,
    this.clientIds = const [],
    this.clientNames = const {},
    this.attendedIds = const [],
    this.status = SessionStatus.booked,
    this.originalTrainerId,
    this.requestId,
    this.pendingClientIds = const [],
  });

  final String id;
  final String trainerId;
  final String? trainerName;
  final String branchId;
  final String dayKey;
  final int hour;
  final TrainingType type;
  final List<String> clientIds;
  final Map<String, String> clientNames;
  final List<String> attendedIds;
  final SessionStatus status;

  /// When a cover trainer runs this session on the original trainer's day off.
  final String? originalTrainerId;

  /// Approval request that created this session (off-day bookings).
  final String? requestId;

  /// Members whose spot is held for a pending off-day request.
  final List<String> pendingClientIds;

  bool get isPending => status == SessionStatus.pending;

  bool isPendingFor(String clientId) => isPending || pendingClientIds.contains(clientId);

  int get capacity => type.capacity;
  int get spotsLeft => capacity - clientIds.length;
  bool get isFull => spotsLeft <= 0;
  bool get isActive => status != SessionStatus.cancelled;

  DateTime get startAt {
    final d = DateX.parseDay(dayKey);
    return DateTime(d.year, d.month, d.day, hour);
  }

  String get label => '${DateX.pretty(startAt)} · ${DateX.hourLabel(hour)}';

  factory TrainingSession.fromRow(Map<String, dynamic> m) => TrainingSession(
        id: SbX.str(m, 'id'),
        trainerId: SbX.str(m, 'trainerId', 'trainer_id'),
        trainerName: SbX.optStr(m, 'trainerName', 'trainer_name'),
        branchId: SbX.str(m, 'branchId', 'branch_id'),
        dayKey: SbX.str(m, 'dayKey', 'day_key'),
        hour: SbX.intVal(m, 'hour'),
        type: TrainingType.fromKey(SbX.optStr(m, 'type')),
        clientIds: SbX.strList(m, 'clientIds', 'client_ids'),
        clientNames: SbX.strMap(m, 'clientNames', 'client_names'),
        attendedIds: SbX.strList(m, 'attendedIds', 'attended_ids'),
        status: SessionStatus.fromKey(SbX.optStr(m, 'status')),
        originalTrainerId: SbX.optStr(m, 'originalTrainerId', 'original_trainer_id'),
        requestId: SbX.optStr(m, 'requestId', 'request_id'),
        pendingClientIds: SbX.strList(m, 'pendingClientIds', 'pending_client_ids'),
      );

  Map<String, dynamic> toRow() => {
        'id': id,
        'trainer_id': trainerId,
        'trainer_name': trainerName,
        'branch_id': branchId,
        'day_key': dayKey,
        'hour': hour,
        'start_at': SbX.iso(startAt),
        'type': type.key,
        'capacity': capacity,
        'client_ids': clientIds,
        'client_names': clientNames,
        'attended_ids': attendedIds,
        'status': status.key,
        'original_trainer_id': originalTrainerId,
        'request_id': requestId,
        'pending_client_ids': pendingClientIds,
      };

  @override
  List<Object?> get props => [
        id,
        trainerId,
        dayKey,
        hour,
        type,
        clientIds,
        clientNames,
        attendedIds,
        pendingClientIds,
        status,
        originalTrainerId,
      ];
}
