import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/utils/date_x.dart';

enum RequestType {
  /// Member wants to train on their trainer's day off.
  offDayBooking('off_day_booking', 'Off-day Session'),

  /// Assistant (or crew) leave request, approved by the manager.
  leave('leave', 'Leave'),

  /// Branch transfer of a crew member (director).
  transfer('transfer', 'Transfer');

  const RequestType(this.key, this.label);
  final String key;
  final String label;

  static RequestType fromKey(String? k) =>
      RequestType.values.firstWhere((t) => t.key == k, orElse: () => RequestType.leave);
}

/// Workflow stage.
/// Off-day: pendingTrainer -> (pendingMember) -> pendingCover -> pendingManager -> approved.
/// Leave: pendingAssistant -> pendingManager -> approved (or pendingDirector).
enum RequestStatus {
  pendingTrainer('pending_trainer', 'Awaiting Trainer'),
  pendingMember('pending_member', 'Awaiting Member'),
  pendingCover('pending_cover', 'Awaiting Cover Trainer'),
  pendingAssistant('pending_assistant', 'Awaiting Assistant'),
  pendingManager('pending_manager', 'Awaiting Manager'),
  pendingDirector('pending_director', 'Awaiting Director'),
  approved('approved', 'Approved'),
  rejected('rejected', 'Rejected'),
  cancelled('cancelled', 'Cancelled');

  const RequestStatus(this.key, this.label);
  final String key;
  final String label;

  bool get isPending => key.startsWith('pending');

  static RequestStatus fromKey(String? k) => RequestStatus.values.firstWhere(
    (s) => s.key == k,
    orElse: () => RequestStatus.pendingManager,
  );
}

/// Audit trail entry.
class RequestEvent extends Equatable {
  const RequestEvent({
    required this.byId,
    required this.byName,
    required this.role,
    required this.action,
    required this.at,
    this.note,
  });

  final String byId;
  final String byName;
  final String role;
  final String action;
  final DateTime at;
  final String? note;

  factory RequestEvent.fromMap(Map<String, dynamic> m) => RequestEvent(
    byId: FsX.str(m['byId']),
    byName: FsX.str(m['byName']),
    role: FsX.str(m['role']),
    action: FsX.str(m['action']),
    at: FsX.date(m['at']) ?? DateTime.now(),
    note: FsX.strOrNull(m['note']),
  );

  Map<String, dynamic> toMap() => {
    'byId': byId,
    'byName': byName,
    'role': role,
    'action': action,
    'at': Timestamp.fromDate(at),
    'note': note,
  };

  @override
  List<Object?> get props => [byId, action, at, note];
}

/// Request doc at `requests/{id}`.
class AppRequest extends Equatable {
  const AppRequest({
    required this.id,
    required this.type,
    required this.status,
    required this.branchId,
    required this.createdById,
    required this.createdByName,
    required this.createdByRole,
    required this.createdAt,
    this.trainerId,
    this.trainerName,
    this.clientId,
    this.clientName,
    this.dayKey,
    this.hour,
    this.sessionType,
    this.coverTrainerId,
    this.coverTrainerName,
    this.fromDay,
    this.toDay,
    this.reason,
    this.breakApproverId,
    this.breakApproverName,
    this.targetUserId,
    this.targetUserName,
    this.toBranchId,
    this.toBranchName,
    this.history = const [],
    this.participantIds = const [],
    this.cancelReason,
    this.joinsGroup = false,
    this.holdSessionId,
  });

  final String id;
  final RequestType type;
  final RequestStatus status;
  final String branchId;
  final String createdById;
  final String createdByName;
  final String createdByRole;
  final DateTime createdAt;

  // Off-day booking.
  final String? trainerId;
  final String? trainerName;
  final String? clientId;
  final String? clientName;
  final String? dayKey;
  final int? hour;
  final String? sessionType;
  final String? coverTrainerId;
  final String? coverTrainerName;

  // Leave.
  final String? fromDay;
  final String? toDay;
  final String? reason;

  /// Optional trainer appointed to approve breaks while on leave.
  final String? breakApproverId;
  final String? breakApproverName;

  // Transfer.
  final String? targetUserId;
  final String? targetUserName;
  final String? toBranchId;
  final String? toBranchName;

  final List<RequestEvent> history;

  /// Everyone involved in the cycle (requester, trainers, approvers). Used to
  /// show the request and its history to all of them.
  final List<String> participantIds;

  /// Why the request was cancelled / rejected (shown to the member).
  final String? cancelReason;

  /// Off-day: the member joins an existing group at the cover trainer's hour.
  final bool joinsGroup;

  /// Off-day: session doc holding the cover trainer's hour while pending.
  final String? holdSessionId;

  /// Who has to act now, for "waiting on" labels.
  String get holderLabel => switch (status) {
    RequestStatus.pendingTrainer => trainerName ?? 'Trainer',
    RequestStatus.pendingMember => clientName ?? 'Member',
    RequestStatus.pendingCover => coverTrainerName ?? 'Cover trainer',
    RequestStatus.pendingAssistant => 'Assistant',
    RequestStatus.pendingManager =>
      type == RequestType.offDayBooking ? 'Manager / Assistant' : 'Manager',
    RequestStatus.pendingDirector => 'Director',
    _ => '',
  };

  String get title => switch (type) {
    RequestType.offDayBooking => '${clientName ?? 'Member'} · off-day session',
    RequestType.leave => '$createdByName · leave',
    RequestType.transfer => '${targetUserName ?? ''} · transfer',
  };

  String get subtitle => switch (type) {
    RequestType.offDayBooking =>
      dayKey == null
          ? ''
          : '${DateX.pretty(DateX.parseDay(dayKey!))} · ${DateX.hourLabel(hour ?? 0)}',
    RequestType.leave =>
      fromDay == null
          ? ''
          : fromDay == toDay || toDay == null
          ? DateX.pretty(DateX.parseDay(fromDay!))
          : '${DateX.short(DateX.parseDay(fromDay!))} → ${DateX.short(DateX.parseDay(toDay!))}',
    RequestType.transfer => 'To ${toBranchName ?? '-'}',
  };

  factory AppRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return AppRequest(
      id: doc.id,
      type: RequestType.fromKey(m['type'] as String?),
      status: RequestStatus.fromKey(m['status'] as String?),
      branchId: FsX.str(m['branchId']),
      createdById: FsX.str(m['createdById']),
      createdByName: FsX.str(m['createdByName']),
      createdByRole: FsX.str(m['createdByRole']),
      createdAt: FsX.date(m['createdAt']) ?? DateTime.now(),
      trainerId: FsX.strOrNull(m['trainerId']),
      trainerName: FsX.strOrNull(m['trainerName']),
      clientId: FsX.strOrNull(m['clientId']),
      clientName: FsX.strOrNull(m['clientName']),
      dayKey: FsX.strOrNull(m['dayKey']),
      hour: FsX.integer(m['hour']),
      sessionType: FsX.strOrNull(m['sessionType']),
      coverTrainerId: FsX.strOrNull(m['coverTrainerId']),
      coverTrainerName: FsX.strOrNull(m['coverTrainerName']),
      fromDay: FsX.strOrNull(m['fromDay']),
      toDay: FsX.strOrNull(m['toDay']),
      reason: FsX.strOrNull(m['reason']),
      breakApproverId: FsX.strOrNull(m['breakApproverId']),
      breakApproverName: FsX.strOrNull(m['breakApproverName']),
      targetUserId: FsX.strOrNull(m['targetUserId']),
      targetUserName: FsX.strOrNull(m['targetUserName']),
      toBranchId: FsX.strOrNull(m['toBranchId']),
      toBranchName: FsX.strOrNull(m['toBranchName']),
      history: (m['history'] is List)
          ? (m['history'] as List)
                .whereType<Map>()
                .map((e) => RequestEvent.fromMap(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      participantIds: FsX.strList(m['participantIds']),
      cancelReason: FsX.strOrNull(m['cancelReason']),
      joinsGroup: FsX.boolean(m['joinsGroup']),
      holdSessionId: FsX.strOrNull(m['holdSessionId']),
    );
  }

  Map<String, dynamic> toMap() => FsX.compact({
    'type': type.key,
    'status': status.key,
    'branchId': branchId,
    'createdById': createdById,
    'createdByName': createdByName,
    'createdByRole': createdByRole,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': FieldValue.serverTimestamp(),
    'trainerId': trainerId,
    'trainerName': trainerName,
    'clientId': clientId,
    'clientName': clientName,
    'dayKey': dayKey,
    'hour': hour,
    'sessionType': sessionType,
    'coverTrainerId': coverTrainerId,
    'coverTrainerName': coverTrainerName,
    'fromDay': fromDay,
    'toDay': toDay,
    'reason': reason,
    'breakApproverId': breakApproverId,
    'breakApproverName': breakApproverName,
    'targetUserId': targetUserId,
    'targetUserName': targetUserName,
    'toBranchId': toBranchId,
    'toBranchName': toBranchName,
    'history': history.map((e) => e.toMap()).toList(),
    'participantIds': participantIds,
    'cancelReason': cancelReason,
    'joinsGroup': joinsGroup,
    'holdSessionId': holdSessionId,
  });

  @override
  List<Object?> get props => [
    id,
    type,
    status,
    history,
    coverTrainerId,
    cancelReason,
    joinsGroup,
    holdSessionId,
    participantIds,
  ];
}
