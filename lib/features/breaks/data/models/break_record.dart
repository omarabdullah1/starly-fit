import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';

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

/// A "raised hand" break request in `public.breaks`.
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

  factory BreakRecord.fromRow(Map<String, dynamic> m) => BreakRecord(
        id: SbX.str(m, 'id'),
        trainerId: SbX.str(m, 'trainerId', 'trainer_id'),
        trainerName: SbX.str(m, 'trainerName', 'trainer_name'),
        branchId: SbX.str(m, 'branchId', 'branch_id'),
        dayKey: SbX.str(m, 'dayKey', 'day_key'),
        status: BreakStatus.fromKey(SbX.optStr(m, 'status')),
        requestedAt: SbX.ts(SbX.pick(m, 'requestedAt', 'requested_at')) ?? DateTime.now(),
        plannedMinutes: SbX.intVal(m, 'plannedMinutes', 'planned_minutes', 15),
        decidedById: SbX.optStr(m, 'decidedById', 'decided_by_id'),
        decidedByName: SbX.optStr(m, 'decidedByName', 'decided_by_name'),
        startedAt: SbX.ts(SbX.pick(m, 'startedAt', 'started_at')),
        endedAt: SbX.ts(SbX.pick(m, 'endedAt', 'ended_at')),
      );

  Map<String, dynamic> toRow() => SbX.compact({
        'trainer_id': trainerId,
        'trainer_name': trainerName,
        'branch_id': branchId,
        'day_key': dayKey,
        'status': status.key,
        'requested_at': SbX.iso(requestedAt),
        'planned_minutes': plannedMinutes,
        'decided_by_id': decidedById,
        'decided_by_name': decidedByName,
        'started_at': SbX.iso(startedAt),
        'ended_at': SbX.iso(endedAt),
      });

  @override
  List<Object?> get props => [id, status, startedAt, endedAt, decidedById, plannedMinutes];
}

/// Temporary appointment of a trainer as break approver
/// (`public.delegations`), created by an assistant with manager permission.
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

  factory BreakDelegation.fromRow(Map<String, dynamic> m) => BreakDelegation(
        id: SbX.str(m, 'id'),
        branchId: SbX.str(m, 'branchId', 'branch_id'),
        delegateId: SbX.str(m, 'delegateId', 'delegate_id'),
        delegateName: SbX.str(m, 'delegateName', 'delegate_name'),
        fromDay: SbX.str(m, 'fromDay', 'from_day'),
        toDay: SbX.str(m, 'toDay', 'to_day'),
        createdById: SbX.str(m, 'createdById', 'created_by_id'),
        createdByName: SbX.str(m, 'createdByName', 'created_by_name'),
        reason: SbX.optStr(m, 'reason'),
        leaveRequestId: SbX.optStr(m, 'leaveRequestId', 'leave_request_id'),
        active: SbX.boolVal(m, 'active', null, true),
      );

  Map<String, dynamic> toRow() => SbX.compact({
        'branch_id': branchId,
        'delegate_id': delegateId,
        'delegate_name': delegateName,
        'from_day': fromDay,
        'to_day': toDay,
        'created_by_id': createdById,
        'created_by_name': createdByName,
        'reason': reason,
        'leave_request_id': leaveRequestId,
        'active': active,
      });

  @override
  List<Object?> get props => [id, delegateId, fromDay, toDay, active];
}
