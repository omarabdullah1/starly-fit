import 'package:equatable/equatable.dart';

import '../../../../core/supabase/supabase_x.dart';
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
  scheduleChange('schedule_change', 'Schedule Change'),

  /// New coach registered via Manager/Director QR awaiting approval.
  coachOnboarding('coach_onboarding', 'Coach Onboarding');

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
        byId: SbX.str(m, 'byId', 'by_id'),
        byName: SbX.str(m, 'byName', 'by_name'),
        role: SbX.str(m, 'role'),
        action: SbX.str(m, 'action'),
        at: SbX.ts(SbX.pick(m, 'at')) ?? DateTime.now(),
        note: SbX.optStr(m, 'note'),
      );

  Map<String, dynamic> toMap() => SbX.compact({
        'byId': byId,
        'byName': byName,
        'role': role,
        'action': action,
        'at': SbX.iso(at),
        'note': note,
      });

  @override
  List<Object?> get props => [byId, action, at, note];
}

/// Request row in `public.requests`.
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
    if (type == RequestType.coachJoin &&
        status == RequestStatus.pendingMember &&
        coachAccepted) {
      return 'Accepted';
    }
    if (type == RequestType.coachJoin &&
        status == RequestStatus.pendingTrainer &&
        coachAccepted) {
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
        RequestType.coachOnboarding =>
          '${targetUserName ?? createdByName} · new coach',
      };

  String get subtitle => switch (type) {
        RequestType.offDayBooking => dayKey == null
            ? ''
            : '${DateX.pretty(DateX.parseDay(dayKey!))} · ${DateX.hourLabel(hour ?? 0)}',
        RequestType.leave => fromDay == null
            ? ''
            : fromDay == toDay || toDay == null
                ? DateX.pretty(DateX.parseDay(fromDay!))
                : '${DateX.short(DateX.parseDay(fromDay!))} → ${DateX.short(DateX.parseDay(toDay!))}',
        RequestType.transfer => 'To ${toBranchName ?? '-'}',
        RequestType.coachJoin => !coachAccepted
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
        RequestType.clientTransfer => transferPermanent
            ? 'From ${trainerName ?? '-'} · Permanent'
            : 'From ${trainerName ?? '-'} · ${fromDay ?? ''} → ${toDay ?? fromDay ?? ''}',
        RequestType.scheduleChange =>
          '${ShiftType.fromKey(requestedShift).label} · '
              '${DateX.hourLabel(requestedStartHour ?? 6)}–${DateX.hourLabel(requestedEndHour ?? 15)}',
        RequestType.coachOnboarding =>
          '${ShiftType.fromKey(requestedShift).label} · '
              '${DateX.hourLabel(requestedStartHour ?? 6)}–${DateX.hourLabel(requestedEndHour ?? 15)} · '
              'Awaiting manager approval',
      };

  factory AppRequest.fromRow(Map<String, dynamic> m) => AppRequest(
        id: SbX.str(m, 'id'),
        type: RequestType.fromKey(SbX.optStr(m, 'type')),
        status: RequestStatus.fromKey(SbX.optStr(m, 'status')),
        branchId: SbX.str(m, 'branchId', 'branch_id'),
        createdById: SbX.str(m, 'createdById', 'created_by_id'),
        createdByName: SbX.str(m, 'createdByName', 'created_by_name'),
        createdByRole: SbX.str(m, 'createdByRole', 'created_by_role'),
        createdAt: SbX.ts(SbX.pick(m, 'createdAt', 'created_at')) ?? DateTime.now(),
        trainerId: SbX.optStr(m, 'trainerId', 'trainer_id'),
        trainerName: SbX.optStr(m, 'trainerName', 'trainer_name'),
        clientId: SbX.optStr(m, 'clientId', 'client_id'),
        clientName: SbX.optStr(m, 'clientName', 'client_name'),
        dayKey: SbX.optStr(m, 'dayKey', 'day_key'),
        hour: SbX.optInt(m, 'hour'),
        sessionType: SbX.optStr(m, 'sessionType', 'session_type'),
        coverTrainerId: SbX.optStr(m, 'coverTrainerId', 'cover_trainer_id'),
        coverTrainerName: SbX.optStr(m, 'coverTrainerName', 'cover_trainer_name'),
        fromDay: SbX.optStr(m, 'fromDay', 'from_day'),
        toDay: SbX.optStr(m, 'toDay', 'to_day'),
        reason: SbX.optStr(m, 'reason'),
        breakApproverId: SbX.optStr(m, 'breakApproverId', 'break_approver_id'),
        breakApproverName: SbX.optStr(m, 'breakApproverName', 'break_approver_name'),
        targetUserId: SbX.optStr(m, 'targetUserId', 'target_user_id'),
        targetUserName: SbX.optStr(m, 'targetUserName', 'target_user_name'),
        toBranchId: SbX.optStr(m, 'toBranchId', 'to_branch_id'),
        toBranchName: SbX.optStr(m, 'toBranchName', 'to_branch_name'),
        toTrainerId: SbX.optStr(m, 'toTrainerId', 'to_trainer_id'),
        toTrainerName: SbX.optStr(m, 'toTrainerName', 'to_trainer_name'),
        transferPermanent: SbX.boolVal(m, 'transferPermanent', 'transfer_permanent', true),
        transferSessions: SbX.optInt(m, 'transferSessions', 'transfer_sessions'),
        packageSessions: SbX.optInt(m, 'packageSessions', 'package_sessions'),
        packagePrice: SbX.optDbl(m, 'packagePrice', 'package_price'),
        discountPct: SbX.intVal(m, 'discountPct', 'discount_pct'),
        finalAmount: SbX.optDbl(m, 'finalAmount', 'final_amount'),
        paymentMethod: SbX.optStr(m, 'paymentMethod', 'payment_method'),
        receiptUrl: SbX.optStr(m, 'receiptUrl', 'receipt_url'),
        convertedToCash: SbX.boolVal(m, 'convertedToCash', 'converted_to_cash'),
        coachAccepted: SbX.boolVal(m, 'coachAccepted', 'coach_accepted'),
        requestedShift: SbX.optStr(m, 'requestedShift', 'requested_shift'),
        requestedStartHour: SbX.optInt(
          m,
          'requestedStartHour',
          'requested_start_hour',
        ),
        requestedEndHour: SbX.optInt(m, 'requestedEndHour', 'requested_end_hour'),
        requestedDays: SbX.intList(m, 'requestedDays', 'requested_days'),
        history: (SbX.pick(m, 'history') is List)
            ? (SbX.pick(m, 'history') as List)
                .whereType<Map>()
                .map((e) => RequestEvent.fromMap(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        participantIds: SbX.strList(m, 'participantIds', 'participant_ids'),
        cancelReason: SbX.optStr(m, 'cancelReason', 'cancel_reason'),
        joinsGroup: SbX.boolVal(m, 'joinsGroup', 'joins_group'),
        holdSessionId: SbX.optStr(m, 'holdSessionId', 'hold_session_id'),
      );

  Map<String, dynamic> toRow() => SbX.compact({
        'type': type.key,
        'status': status.key,
        'branch_id': branchId,
        'created_by_id': createdById,
        'created_by_name': createdByName,
        'created_by_role': createdByRole,
        'created_at': SbX.iso(createdAt),
        'updated_at': SbX.iso(DateTime.now()),
        'trainer_id': trainerId,
        'trainer_name': trainerName,
        'client_id': clientId,
        'client_name': clientName,
        'day_key': dayKey,
        'hour': hour,
        'session_type': sessionType,
        'cover_trainer_id': coverTrainerId,
        'cover_trainer_name': coverTrainerName,
        'from_day': fromDay,
        'to_day': toDay,
        'reason': reason,
        'break_approver_id': breakApproverId,
        'break_approver_name': breakApproverName,
        'target_user_id': targetUserId,
        'target_user_name': targetUserName,
        'to_branch_id': toBranchId,
        'to_branch_name': toBranchName,
        'to_trainer_id': toTrainerId,
        'to_trainer_name': toTrainerName,
        'transfer_permanent': transferPermanent,
        'transfer_sessions': transferSessions,
        'package_sessions': packageSessions,
        'package_price': packagePrice,
        'discount_pct': discountPct,
        'final_amount': finalAmount,
        'payment_method': paymentMethod,
        'receipt_url': receiptUrl,
        'converted_to_cash': convertedToCash,
        'coach_accepted': coachAccepted,
        'requested_shift': requestedShift,
        'requested_start_hour': requestedStartHour,
        'requested_end_hour': requestedEndHour,
        'requested_days': requestedDays,
        'history': history.map((e) => e.toMap()).toList(),
        'participant_ids': participantIds,
        'cancel_reason': cancelReason,
        'joins_group': joinsGroup,
        'hold_session_id': holdSessionId,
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
