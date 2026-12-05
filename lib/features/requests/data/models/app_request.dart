import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/utils/date_x.dart';
import '../../../auth/data/models/app_user.dart';

enum RequestType {
  /// Member wants to train on their trainer's day off.
  offDayBooking('off_day_booking', 'Off-day Session'),

  /// Assistant (or crew) leave request, approved by the manager.
  leave('leave', 'Leave'),

  /// Branch transfer of a crew member (director).
  transfer('transfer', 'Branch Transfer'),

  /// Member scans a coach QR to join them: Coach accepts -> Member chooses payment -> Coach confirms.
  coachJoin('coach_join', 'Coach Join'),

  /// Member subscription renewal (Cash / InstaPay + optional discount).
  subscriptionRenewal('subscription_renewal', 'Renewal'),

  /// Trainer request to unlock the 15% discount tier (Director only).
  discountUnlock('discount_unlock', '15% Discount'),

  /// Transfer a member (and subscription) from one trainer to another.
  clientTransfer('client_transfer', 'Member Transfer'),

  /// Trainer request to change working shift / hours.
  scheduleChange('schedule_change', 'Schedule Change');

  const RequestType(this.key, this.label);
  final String key;
  final String label;

  static RequestType fromKey(String? k) =>
      RequestType.values.firstWhere((t) => t.key == k, orElse: () => RequestType.leave);
}

/// Workflow stage.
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
    this.toTrainerId,
    this.toTrainerName,
    this.transferPermanent = true,
    this.transferSessions,
    this.packageSessions,
    this.packagePrice,
    this.discountPct = 0,
    this.finalAmount,
    this.paymentMethod,
    this.receiptUrl,
    this.convertedToCash = false,
    this.coachAccepted = false,
    this.requestedShift,
    this.requestedStartHour,
    this.requestedEndHour,
    this.requestedDays = const [],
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

  final String? trainerId;
  final String? trainerName;
  final String? clientId;
  final String? clientName;
  final String? dayKey;
  final int? hour;
  final String? sessionType;
  final String? coverTrainerId;
  final String? coverTrainerName;

  final String? fromDay;
  final String? toDay;
  final String? reason;

  final String? breakApproverId;
  final String? breakApproverName;

  final String? targetUserId;
  final String? targetUserName;
  final String? toBranchId;
  final String? toBranchName;

  final String? toTrainerId;
  final String? toTrainerName;
  final bool transferPermanent;
  final int? transferSessions;

  final int? packageSessions;
  final double? packagePrice;
  final int discountPct;
  final double? finalAmount;
  final String? paymentMethod;
  final String? receiptUrl;
  final bool convertedToCash;

  /// For [RequestType.coachJoin]: true once the coach accepts the join request
  /// and before/during member payment selection.
  final bool coachAccepted;

  final String? requestedShift;
  final int? requestedStartHour;
  final int? requestedEndHour;
  final List<int> requestedDays;

  final List<RequestEvent> history;
  final List<String> participantIds;
  final String? cancelReason;
  final bool joinsGroup;
  final String? holdSessionId;

  /// Status badge text (shows "Accepted" when a coachJoin awaits member payment).
  String get statusBadgeLabel {
    if (type == RequestType.coachJoin && status == RequestStatus.pendingMember && coachAccepted) {
      return 'Accepted';
    }
    if (type == RequestType.coachJoin && status == RequestStatus.pendingTrainer && coachAccepted) {
      return 'Confirm Payment';
    }
    return status.label;
  }

  /// Who has to act now, for "waiting on" labels.
  String get holderLabel => switch (status) {
    RequestStatus.pendingTrainer =>
      type == RequestType.coachJoin && coachAccepted
          ? '${trainerName ?? 'Coach'} (confirm payment)'
          : (trainerName ?? 'Trainer'),
    RequestStatus.pendingMember =>
      type == RequestType.coachJoin && coachAccepted
          ? '${clientName ?? 'Member'} (select payment)'
          : (clientName ?? 'Member'),
    RequestStatus.pendingCover => coverTrainerName ?? 'Cover trainer',
    RequestStatus.pendingAssistant => 'Assistant',
    RequestStatus.pendingManager => switch (type) {
      RequestType.offDayBooking || RequestType.clientTransfer => 'Manager / Assistant',
      _ => 'Manager',
    },
    RequestStatus.pendingDirector => 'Director',
    _ => '',
  };

  String get title => switch (type) {
    RequestType.offDayBooking => '${clientName ?? 'Member'} · off-day session',
    RequestType.leave => '$createdByName · leave',
    RequestType.transfer => '${targetUserName ?? ''} · branch transfer',
    RequestType.coachJoin =>
      '${clientName ?? createdByName} ↔ Coach ${trainerName ?? '-'}',
    RequestType.subscriptionRenewal =>
      '${clientName ?? createdByName} · ${packageSessions ?? 0} sessions (${trainerName ?? 'Coach'})',
    RequestType.discountUnlock => '$createdByName · 15% discount unlock',
    RequestType.clientTransfer =>
      '${clientName ?? 'Member'} → ${toTrainerName ?? 'New coach'}',
    RequestType.scheduleChange => '$createdByName · shift change',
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
    RequestType.coachJoin =>
      !coachAccepted
          ? 'Awaiting coach approval (${sessionType == 'group' ? 'Group' : '1:1'})'
          : paymentMethod == null
          ? 'Accepted · ${packageSessions ?? 0} sessions (${finalAmount?.toStringAsFixed(0) ?? '0'} EGP) — Tap to choose payment'
          : '${packageSessions ?? 0} sessions · ${paymentMethod == 'instapay' ? 'InstaPay' : 'Cash'}'
                '${convertedToCash ? ' (Converted to Cash)' : ''}'
                '${finalAmount != null ? ' · ${finalAmount!.toStringAsFixed(0)} EGP' : ''}',
    RequestType.subscriptionRenewal =>
      '${paymentMethod == 'instapay' ? 'InstaPay' : 'Cash'}'
          '${convertedToCash ? ' (Converted to Cash)' : ''}'
          '${finalAmount != null ? ' · ${finalAmount!.toStringAsFixed(0)} EGP' : ''}',
    RequestType.discountUnlock =>
      clientName != null ? 'For $clientName' : 'Permanent 15% trainer tier',
    RequestType.clientTransfer =>
      transferPermanent
          ? 'From ${trainerName ?? '-'} · Permanent'
          : 'From ${trainerName ?? '-'} · ${fromDay ?? ''} → ${toDay ?? fromDay ?? ''}',
    RequestType.scheduleChange =>
      '${ShiftType.fromKey(requestedShift).label} · '
          '${DateX.hourLabel(requestedStartHour ?? 6)}–${DateX.hourLabel(requestedEndHour ?? 15)}',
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
      toTrainerId: FsX.strOrNull(m['toTrainerId']),
      toTrainerName: FsX.strOrNull(m['toTrainerName']),
      transferPermanent: FsX.boolean(m['transferPermanent'], true),
      transferSessions: FsX.integer(m['transferSessions']),
      packageSessions: FsX.integer(m['packageSessions']),
      packagePrice: FsX.dbl(m['packagePrice']),
      discountPct: FsX.integer(m['discountPct']) ?? 0,
      finalAmount: FsX.dbl(m['finalAmount']),
      paymentMethod: FsX.strOrNull(m['paymentMethod']),
      receiptUrl: FsX.strOrNull(m['receiptUrl']),
      convertedToCash: FsX.boolean(m['convertedToCash']),
      coachAccepted: FsX.boolean(m['coachAccepted']),
      requestedShift: FsX.strOrNull(m['requestedShift']),
      requestedStartHour: FsX.integer(m['requestedStartHour']),
      requestedEndHour: FsX.integer(m['requestedEndHour']),
      requestedDays: FsX.intList(m['requestedDays']),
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
    'toTrainerId': toTrainerId,
    'toTrainerName': toTrainerName,
    'transferPermanent': transferPermanent,
    'transferSessions': transferSessions,
    'packageSessions': packageSessions,
    'packagePrice': packagePrice,
    'discountPct': discountPct,
    'finalAmount': finalAmount,
    'paymentMethod': paymentMethod,
    'receiptUrl': receiptUrl,
    'convertedToCash': convertedToCash,
    'coachAccepted': coachAccepted,
    'requestedShift': requestedShift,
    'requestedStartHour': requestedStartHour,
    'requestedEndHour': requestedEndHour,
    'requestedDays': requestedDays,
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
    paymentMethod,
    receiptUrl,
    convertedToCash,
    coachAccepted,
    discountPct,
    finalAmount,
    toTrainerId,
  ];
}
