import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';

enum BreakStatus {
  pending('pending', 'Waiting'),
  active('active', 'On Break'),
  completed('completed', 'Done'),
  rejected('rejected', 'Rejected');

  const BreakStatus(this.key, this.label);
  final String key;
  final String label;

  static BreakStatus fromKey(String? k) =>
      BreakStatus.values.firstWhere((s) => s.key == k, orElse: () => BreakStatus.pending);
}

/// A "raised hand" break request at `breaks/{id}`.
class BreakRecord extends Equatable {
  const BreakRecord({
    required this.id,
    required this.trainerId,
    required this.trainerName,
    required this.branchId,
    required this.dayKey,
    required this.status,
    required this.requestedAt,
    required this.plannedMinutes,
    this.decidedById,
    this.decidedByName,
    this.startedAt,
    this.endedAt,
  });

  final String id;
  final String trainerId;
  final String trainerName;
  final String branchId;
  final String dayKey;
  final BreakStatus status;
  final DateTime requestedAt;
  final int plannedMinutes;
  final String? decidedById;
  final String? decidedByName;
  final DateTime? startedAt;
  final DateTime? endedAt;

  /// Minutes actually used (running breaks count until now).
  int get usedMinutes {
    if (startedAt == null) return 0;
    final end = endedAt ?? DateTime.now();
    return end.difference(startedAt!).inMinutes.clamp(0, 600);
  }

  DateTime? get endsAt => startedAt?.add(Duration(minutes: plannedMinutes));

  factory BreakRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return BreakRecord(
      id: doc.id,
      trainerId: FsX.str(m['trainerId']),
      trainerName: FsX.str(m['trainerName']),
      branchId: FsX.str(m['branchId']),
      dayKey: FsX.str(m['dayKey']),
      status: BreakStatus.fromKey(m['status'] as String?),
      requestedAt: FsX.date(m['requestedAt']) ?? DateTime.now(),
      plannedMinutes: FsX.integer(m['plannedMinutes']) ?? 15,
      decidedById: FsX.strOrNull(m['decidedById']),
      decidedByName: FsX.strOrNull(m['decidedByName']),
      startedAt: FsX.date(m['startedAt']),
      endedAt: FsX.date(m['endedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'trainerId': trainerId,
    'trainerName': trainerName,
    'branchId': branchId,
    'dayKey': dayKey,
    'status': status.key,
    'requestedAt': Timestamp.fromDate(requestedAt),
    'plannedMinutes': plannedMinutes,
    'decidedById': decidedById,
    'decidedByName': decidedByName,
    'startedAt': FsX.ts(startedAt),
    'endedAt': FsX.ts(endedAt),
  };

  @override
  List<Object?> get props => [id, status, startedAt, endedAt, decidedById, plannedMinutes];
}

/// Temporary appointment of a trainer as break approver
/// (`delegations/{id}`), created by an assistant with manager permission.
class BreakDelegation extends Equatable {
  const BreakDelegation({
    required this.id,
    required this.branchId,
    required this.delegateId,
    required this.delegateName,
    required this.fromDay,
    required this.toDay,
    required this.createdById,
    required this.createdByName,
    this.reason,
    this.leaveRequestId,
    this.active = true,
  });

  final String id;
  final String branchId;
  final String delegateId;
  final String delegateName;
  final String fromDay;
  final String toDay;
  final String createdById;
  final String createdByName;
  final String? reason;
  final String? leaveRequestId;
  final bool active;

  bool coversDay(String dayKey) =>
      active && dayKey.compareTo(fromDay) >= 0 && dayKey.compareTo(toDay) <= 0;

  factory BreakDelegation.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return BreakDelegation(
      id: doc.id,
      branchId: FsX.str(m['branchId']),
      delegateId: FsX.str(m['delegateId']),
      delegateName: FsX.str(m['delegateName']),
      fromDay: FsX.str(m['fromDay']),
      toDay: FsX.str(m['toDay']),
      createdById: FsX.str(m['createdById']),
      createdByName: FsX.str(m['createdByName']),
      reason: FsX.strOrNull(m['reason']),
      leaveRequestId: FsX.strOrNull(m['leaveRequestId']),
      active: FsX.boolean(m['active'], true),
    );
  }

  Map<String, dynamic> toMap() => {
    'branchId': branchId,
    'delegateId': delegateId,
    'delegateName': delegateName,
    'fromDay': fromDay,
    'toDay': toDay,
    'createdById': createdById,
    'createdByName': createdByName,
    'reason': reason,
    'leaveRequestId': leaveRequestId,
    'active': active,
    'createdAt': FieldValue.serverTimestamp(),
  };

  @override
  List<Object?> get props => [id, delegateId, fromDay, toDay, active];
}
