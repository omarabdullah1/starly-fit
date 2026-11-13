import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/stream_x.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../breaks/data/models/break_record.dart';
import '../../../clients/data/models/client.dart';
import '../models/app_request.dart';
import '../models/request_policy.dart';
import 'requests_repository.dart';

/// Firestore-backed approval workflow repository.
class RequestsRepositoryImpl implements RequestsRepository {
  RequestsRepositoryImpl({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection(FirestorePaths.requests);

  List<AppRequest> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(AppRequest.fromDoc).toList();

  List<AppRequest> _sort(Iterable<AppRequest> list) {
    final unique = {for (final r in list) r.id: r}.values.toList();
    unique.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return unique;
  }

  @override
  Stream<List<AppRequest>> watchFor(AppUser user) {
    Stream<List<AppRequest>> q(Query<Map<String, dynamic>> query) => query.snapshots().map(_map);
    // Every role also sees requests it took part in (cover trainer,
    // approvers), so the whole cycle keeps its history.
    final mine = q(_requests.where('participantIds', arrayContains: user.uid));
    final created = q(_requests.where('createdById', isEqualTo: user.uid));
    final streams = switch (user.role) {
      UserRole.client => [created, mine],
      UserRole.trainer => [q(_requests.where('trainerId', isEqualTo: user.uid)), created, mine],
      UserRole.assistant || UserRole.fitnessManager => [
        q(_requests.where('branchId', isEqualTo: user.branchId ?? '-')),
        created,
        mine,
      ],
      UserRole.fitnessDirector => [q(_requests.orderBy('createdAt', descending: true).limit(300))],
    };
    return StreamX.combineAll(streams).map((lists) => _sort(lists.expand((l) => l)));
  }

  RequestEvent _event(AppUser actor, String action, [String? note]) => RequestEvent(
    byId: actor.uid,
    byName: actor.name,
    role: actor.role.label,
    action: action,
    at: DateTime.now(),
    note: (note == null || note.trim().isEmpty) ? null : note.trim(),
  );

  @override
  Future<Result<void>> createOffDayRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required String dayKey,
    required int hour,
    required TrainingType type,
    String? note,
  }) => guard(() async {
    final dup = await _requests
        .where('createdById', isEqualTo: actor.uid)
        .where('dayKey', isEqualTo: dayKey)
        .get();
    final pendingSame = dup.docs
        .map(AppRequest.fromDoc)
        .any((r) => r.hour == hour && r.status.isPending);
    if (pendingSame) {
      throw Exception('You already requested this hour.');
    }
    final request = AppRequest(
      id: '',
      type: RequestType.offDayBooking,
      status: RequestStatus.pendingTrainer,
      branchId: client.branchId,
      createdById: actor.uid,
      createdByName: client.name,
      createdByRole: actor.role.key,
      createdAt: DateTime.now(),
      trainerId: trainer.uid,
      trainerName: trainer.name,
      clientId: client.id,
      clientName: client.name,
      dayKey: dayKey,
      hour: hour,
      sessionType: client.trainingType == TrainingType.group ? TrainingType.group.key : type.key,
      reason: note,
      history: [_event(actor, 'Requested', note)],
      participantIds: [actor.uid, trainer.uid],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> createLeaveRequest({
    required AppUser actor,
    required String fromDay,
    required String toDay,
    String? reason,
    AppUser? breakApprover,
  }) => guard(() async {
    if (toDay.compareTo(fromDay) < 0) {
      throw Exception('End date must be after start date.');
    }
    if (breakApprover != null &&
        actor.role.isAssistant &&
        !actor.permissions.delegateBreakApprover) {
      throw Exception('Your manager has not allowed you to appoint break approvers.');
    }
    final request = AppRequest(
      id: '',
      type: RequestType.leave,
      status: RequestPolicy.leaveEntry(actor.role),
      branchId: actor.branchId ?? '',
      createdById: actor.uid,
      createdByName: actor.name,
      createdByRole: actor.role.key,
      createdAt: DateTime.now(),
      fromDay: fromDay,
      toDay: toDay,
      reason: reason,
      breakApproverId: breakApprover?.uid,
      breakApproverName: breakApprover?.name,
      history: [_event(actor, 'Requested', reason)],
      participantIds: [actor.uid],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> decide({
    required AppRequest request,
    required AppUser actor,
    required bool approve,
    AppUser? coverTrainer,
    String? note,
  }) => guard(() async {
    if (!RequestPolicy.canAct(request, actor)) {
      throw Exception('You cannot act on this request.');
    }
    if (request.type == RequestType.offDayBooking) {
      await _decideOffDay(request, actor, approve, coverTrainer, note);
      return;
    }

    final next = RequestPolicy.next(request, actor, approve: approve);
    final action = !approve
        ? 'Rejected'
        : next == RequestStatus.approved
        ? 'Final approval'
        : 'Approved';
    final ref = _requests.doc(request.id);
    final update = _update(actor, next, action, note, rejectReason: approve ? null : note);
    if (next == RequestStatus.approved && request.type == RequestType.leave) {
      await _finalizeLeave(request, ref, update, actor);
    } else {
      await ref.update(update);
    }
  });

  Map<String, dynamic> _update(
    AppUser actor,
    RequestStatus next,
    String action,
    String? note, {
    String? rejectReason,
    Map<String, dynamic> extra = const {},
  }) => {
    'status': next.key,
    'updatedAt': FieldValue.serverTimestamp(),
    'history': FieldValue.arrayUnion([_event(actor, action, note).toMap()]),
    'participantIds': FieldValue.arrayUnion([actor.uid]),
    if (rejectReason != null && rejectReason.trim().isNotEmpty) 'cancelReason': rejectReason.trim(),
    ...extra,
  };

  DocumentReference<Map<String, dynamic>> _slotRef(String trainerId, String dayKey, int hour) => _db
      .collection(FirestorePaths.sessions)
      .doc(FirestorePaths.sessionId(trainerId, dayKey, hour));

  /// Why [trainerName]'s hour cannot take this member, or null if it can.
  String? _conflict(TrainingSession? s, String trainerName, String clientId) {
    if (s == null || !s.isActive) return null;
    if (s.clientIds.contains(clientId)) return null;
    if (s.type == TrainingType.oneToOne) {
      return '$trainerName already has a 1:1 session at that hour.';
    }
    if (s.isFull) {
      return "$trainerName's group at that hour is full "
          '(${TrainingType.groupCapacity}/${TrainingType.groupCapacity}).';
    }
    return null;
  }

  Future<void> _decideOffDay(
    AppRequest r,
    AppUser actor,
    bool approve,
    AppUser? cover,
    String? note,
  ) async {
    final ref = _requests.doc(r.id);
    final dayKey = r.dayKey!;
    final hour = r.hour!;

    switch (r.status) {
      // Trainer approves + picks cover (or rejects).
      case RequestStatus.pendingTrainer:
        if (!approve) {
          await ref.update(
            _update(
              actor,
              RequestStatus.rejected,
              'Rejected by trainer',
              note,
              rejectReason: note ?? 'Your trainer declined the request.',
            ),
          );
          return;
        }
        if (cover == null) throw Exception('Pick a cover trainer first.');
        final snap = await _slotRef(cover.uid, dayKey, hour).get();
        final slot = snap.exists ? TrainingSession.fromDoc(snap) : null;
        final conflict = _conflict(slot, cover.name, r.clientId!);
        final coverFields = {
          'coverTrainerId': cover.uid,
          'coverTrainerName': cover.name,
          'participantIds': FieldValue.arrayUnion([actor.uid, cover.uid]),
        };
        if (conflict != null) {
          await ref.update({
            ..._update(
              actor,
              RequestStatus.cancelled,
              'Auto-cancelled',
              conflict,
              rejectReason: conflict,
            ),
            ...coverFields,
          });
          return;
        }
        final groupOpen = slot != null && slot.isActive && slot.type == TrainingType.group;
        final memberIsOneToOne = r.sessionType != TrainingType.group.key;
        final next = groupOpen && memberIsOneToOne
            ? RequestStatus.pendingMember
            : RequestStatus.pendingCover;
        await ref.update({
          ..._update(actor, next, 'Approved · cover: ${cover.name}', note),
          ...coverFields,
          'joinsGroup': groupOpen,
          if (groupOpen) 'sessionType': TrainingType.group.key,
          'cancelReason': FieldValue.delete(),
        });

      // Member confirms joining the cover trainer's group.
      case RequestStatus.pendingMember:
        await ref.update(
          approve
              ? _update(actor, RequestStatus.pendingCover, 'Agreed to join the group', note)
              : _update(
                  actor,
                  RequestStatus.cancelled,
                  'Declined the group',
                  note,
                  rejectReason: 'You declined joining the group session.',
                ),
        );

      // Cover trainer accepts (holds the hour) or declines.
      case RequestStatus.pendingCover:
        if (!approve) {
          await ref.update(
            _update(
              actor,
              RequestStatus.pendingTrainer,
              'Cover declined',
              note,
              extra: {
                'coverTrainerId': FieldValue.delete(),
                'coverTrainerName': FieldValue.delete(),
                'joinsGroup': false,
              },
            ),
          );
          return;
        }
        await _hold(r, actor, ref, note);

      // Manager / permitted assistant: final decision.
      case RequestStatus.pendingManager:
        await _db.runTransaction((tx) async {
          final sessionRef = r.holdSessionId == null
              ? _slotRef(r.coverTrainerId!, dayKey, hour)
              : _db.collection(FirestorePaths.sessions).doc(r.holdSessionId);
          final snap = await tx.get(sessionRef);
          final session = snap.exists ? TrainingSession.fromDoc(snap) : null;
          if (approve) {
            if (session == null || !session.clientIds.contains(r.clientId)) {
              throw Exception('The held hour no longer exists. Ask the trainer to restart.');
            }
            final remaining = session.pendingClientIds.where((c) => c != r.clientId).toList();
            tx.update(sessionRef, {
              'pendingClientIds': FieldValue.arrayRemove([r.clientId]),
              if (session.isPending && remaining.isEmpty) 'status': SessionStatus.booked.key,
            });
            tx.update(ref, _update(actor, RequestStatus.approved, 'Final approval · booked', note));
          } else {
            _releaseInTx(tx, sessionRef, session, r.clientId!);
            tx.update(
              ref,
              _update(
                actor,
                RequestStatus.rejected,
                'Rejected',
                note,
                rejectReason: note ?? 'The manager declined the request.',
              ),
            );
          }
        });

      default:
        throw Exception('This request is already closed.');
    }
  }

  /// Cover accepted: re-check the hour and hold it (pending) for the member.
  Future<void> _hold(
    AppRequest r,
    AppUser actor,
    DocumentReference<Map<String, dynamic>> ref,
    String? note,
  ) async {
    final coverId = r.coverTrainerId!;
    final sessionRef = _slotRef(coverId, r.dayKey!, r.hour!);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(sessionRef);
      final existing = snap.exists ? TrainingSession.fromDoc(snap) : null;
      final conflict = _conflict(existing, r.coverTrainerName ?? 'The cover trainer', r.clientId!);
      if (conflict != null) {
        tx.update(
          ref,
          _update(
            actor,
            RequestStatus.cancelled,
            'Auto-cancelled',
            conflict,
            rejectReason: conflict,
          ),
        );
        return;
      }
      final groupOpen =
          existing != null && existing.isActive && existing.type == TrainingType.group;
      if (groupOpen && !r.joinsGroup && r.sessionType != TrainingType.group.key) {
        // A group opened after the trainer's step: ask the member first.
        tx.update(
          ref,
          _update(
            actor,
            RequestStatus.pendingMember,
            'A group opened at that hour',
            note,
            extra: {'joinsGroup': true, 'sessionType': TrainingType.group.key},
          ),
        );
        return;
      }
      if (existing == null || !existing.isActive) {
        final session = TrainingSession(
          id: sessionRef.id,
          trainerId: coverId,
          trainerName: r.coverTrainerName,
          branchId: r.branchId,
          dayKey: r.dayKey!,
          hour: r.hour!,
          type: TrainingType.fromKey(r.sessionType),
          clientIds: [r.clientId!],
          clientNames: {r.clientId!: r.clientName ?? 'Member'},
          status: SessionStatus.pending,
          pendingClientIds: [r.clientId!],
          originalTrainerId: r.trainerId,
          requestId: r.id,
        );
        tx.set(sessionRef, {...session.toMap(), 'createdAt': FieldValue.serverTimestamp()});
      } else {
        tx.update(sessionRef, {
          'clientIds': FieldValue.arrayUnion([r.clientId]),
          'clientNames.${r.clientId}': r.clientName ?? 'Member',
          'pendingClientIds': FieldValue.arrayUnion([r.clientId]),
        });
      }
      tx.update(
        ref,
        _update(
          actor,
          RequestStatus.pendingManager,
          'Cover accepted · hour held',
          note,
          extra: {'holdSessionId': sessionRef.id},
        ),
      );
    });
  }

  /// Removes the member's held spot; deletes the slot if nobody is left.
  void _releaseInTx(
    Transaction tx,
    DocumentReference<Map<String, dynamic>> sessionRef,
    TrainingSession? session,
    String clientId, {
    bool canChangeStatus = true,
  }) {
    if (session == null || !session.clientIds.contains(clientId)) return;
    final remaining = session.clientIds.where((c) => c != clientId).toList();
    if (remaining.isEmpty) {
      tx.delete(sessionRef);
      return;
    }
    final pendingLeft = session.pendingClientIds.where((c) => c != clientId).toList();
    tx.update(sessionRef, {
      'clientIds': FieldValue.arrayRemove([clientId]),
      'pendingClientIds': FieldValue.arrayRemove([clientId]),
      'clientNames.$clientId': FieldValue.delete(),
      if (canChangeStatus && session.isPending && pendingLeft.isEmpty)
        'status': SessionStatus.booked.key,
    });
  }

  /// Marks the requester off for the range and activates the optional
  /// break-approver delegation.
  Future<void> _finalizeLeave(
    AppRequest r,
    DocumentReference<Map<String, dynamic>> requestRef,
    Map<String, dynamic> update,
    AppUser actor,
  ) async {
    final from = DateX.parseDay(r.fromDay!);
    final to = DateX.parseDay(r.toDay ?? r.fromDay!);
    final days = <String>[
      for (var d = from; !d.isAfter(to); d = d.add(const Duration(days: 1))) DateX.dayKey(d),
    ];
    final batch = _db.batch();
    batch.update(requestRef, update);
    batch.update(_db.collection(FirestorePaths.users).doc(r.createdById), {
      'offDates': FieldValue.arrayUnion(days),
    });
    if (r.breakApproverId != null) {
      final delegation = BreakDelegation(
        id: '',
        branchId: r.branchId,
        delegateId: r.breakApproverId!,
        delegateName: r.breakApproverName ?? 'Trainer',
        fromDay: r.fromDay!,
        toDay: r.toDay ?? r.fromDay!,
        createdById: r.createdById,
        createdByName: r.createdByName,
        reason: 'Covering during leave of ${r.createdByName}',
        leaveRequestId: r.id,
      );
      batch.set(_db.collection(FirestorePaths.delegations).doc(), delegation.toMap());
    }
    await batch.commit();
  }

  @override
  Future<Result<void>> cancel(AppRequest request, AppUser actor) => guard(() async {
    if (!RequestPolicy.canCancel(request, actor)) {
      throw Exception('Only pending requests you created can be cancelled.');
    }
    final ref = _requests.doc(request.id);
    final update = _update(
      actor,
      RequestStatus.cancelled,
      'Cancelled',
      null,
      rejectReason: 'Cancelled by ${actor.name}.',
    );
    final holdId = request.holdSessionId;
    if (holdId == null || request.clientId == null) {
      await ref.update(update);
      return;
    }
    final sessionRef = _db.collection(FirestorePaths.sessions).doc(holdId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(sessionRef);
      _releaseInTx(
        tx,
        sessionRef,
        snap.exists ? TrainingSession.fromDoc(snap) : null,
        request.clientId!,
        canChangeStatus: actor.role.isCrew,
      );
      tx.update(ref, update);
    });
  });
}
