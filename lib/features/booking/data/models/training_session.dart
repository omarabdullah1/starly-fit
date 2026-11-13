import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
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

/// One trainer hour slot at `sessions/{trainerId}_{yyyyMMdd}_{HH}`.
///
/// The first booker decides the slot type: a 1:1 booking locks the hour,
/// a group booking opens it for up to [TrainingType.groupCapacity] members.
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

  factory TrainingSession.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return TrainingSession(
      id: doc.id,
      trainerId: FsX.str(m['trainerId']),
      trainerName: FsX.strOrNull(m['trainerName']),
      branchId: FsX.str(m['branchId']),
      dayKey: FsX.str(m['dayKey']),
      hour: FsX.integer(m['hour']) ?? 0,
      type: TrainingType.fromKey(m['type'] as String?),
      clientIds: FsX.strList(m['clientIds']),
      clientNames: FsX.map(m['clientNames']).map((k, v) => MapEntry(k, v.toString())),
      attendedIds: FsX.strList(m['attendedIds']),
      status: SessionStatus.fromKey(m['status'] as String?),
      originalTrainerId: FsX.strOrNull(m['originalTrainerId']),
      requestId: FsX.strOrNull(m['requestId']),
      pendingClientIds: FsX.strList(m['pendingClientIds']),
    );
  }

  Map<String, dynamic> toMap() => {
    'trainerId': trainerId,
    'trainerName': trainerName,
    'branchId': branchId,
    'dayKey': dayKey,
    'hour': hour,
    'startAt': Timestamp.fromDate(startAt),
    'type': type.key,
    'capacity': capacity,
    'clientIds': clientIds,
    'clientNames': clientNames,
    'attendedIds': attendedIds,
    'status': status.key,
    'originalTrainerId': originalTrainerId,
    'requestId': requestId,
    'pendingClientIds': pendingClientIds,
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
