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
    switch (user.role) {
      case UserRole.client:
        return _requests
            .where('createdById', isEqualTo: user.uid)
            .snapshots()
            .map((s) => _sort(_map(s)));
      case UserRole.trainer:
        // Requests addressed to me + my own leave requests.
        return StreamX.combine2(
          _requests.where('trainerId', isEqualTo: user.uid).snapshots().map(_map),
          _requests.where('createdById', isEqualTo: user.uid).snapshots().map(_map),
          (a, b) => _sort([...a, ...b]),
        );
      case UserRole.assistant:
      case UserRole.fitnessManager:
        return _requests
            .where('branchId', isEqualTo: user.branchId ?? '-')
            .snapshots()
            .map((s) => _sort(_map(s)));
      case UserRole.fitnessDirector:
        return _requests
            .orderBy('createdAt', descending: true)
            .limit(300)
            .snapshots()
            .map((s) => _sort(_map(s)));
    }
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
    final isTrainerStage = request.status == RequestStatus.pendingTrainer;
    if (approve && isTrainerStage && coverTrainer == null) {
      throw Exception('Pick a cover trainer first.');
    }
    final next = RequestPolicy.next(request, actor, approve: approve);
    final action = !approve
        ? 'Rejected'
        : isTrainerStage
        ? 'Approved · cover: ${coverTrainer!.name}'
        : next == RequestStatus.approved
        ? 'Final approval'
        : 'Approved';

    final ref = _requests.doc(request.id);
    final update = <String, dynamic>{
      'status': next.key,
      'updatedAt': FieldValue.serverTimestamp(),
      'history': FieldValue.arrayUnion([_event(actor, action, note).toMap()]),
      if (isTrainerStage && coverTrainer != null) ...{
        'coverTrainerId': coverTrainer.uid,
        'coverTrainerName': coverTrainer.name,
      },
    };

    if (next != RequestStatus.approved) {
      await ref.update(update);
      return;
    }

    switch (request.type) {
      case RequestType.offDayBooking:
        await _finalizeOffDay(request, ref, update);
      case RequestType.leave:
        await _finalizeLeave(request, ref, update, actor);
      case RequestType.transfer:
        await ref.update(update);
    }
  });

  /// Creates the session with the cover trainer, atomically with approval.
  Future<void> _finalizeOffDay(
    AppRequest r,
    DocumentReference<Map<String, dynamic>> requestRef,
    Map<String, dynamic> update,
  ) async {
    final coverId = r.coverTrainerId;
    if (coverId == null || r.dayKey == null || r.hour == null) {
      throw Exception('Request is missing cover trainer or time.');
    }
    final coverSnap = await _db.collection(FirestorePaths.users).doc(coverId).get();
    final cover = AppUser.fromDoc(coverSnap);
    final type = TrainingType.fromKey(r.sessionType);
    final sessionRef = _db
        .collection(FirestorePaths.sessions)
        .doc(FirestorePaths.sessionId(coverId, r.dayKey!, r.hour!));

    await _db.runTransaction((tx) async {
      final snap = await tx.get(sessionRef);
      final existing = snap.exists ? TrainingSession.fromDoc(snap) : null;
      if (existing == null || !existing.isActive) {
        final session = TrainingSession(
          id: sessionRef.id,
          trainerId: coverId,
          trainerName: cover.name,
          branchId: r.branchId,
          dayKey: r.dayKey!,
          hour: r.hour!,
          type: type,
          clientIds: [r.clientId!],
          clientNames: {r.clientId!: r.clientName ?? 'Member'},
          originalTrainerId: r.trainerId,
          requestId: r.id,
        );
        tx.set(sessionRef, {...session.toMap(), 'createdAt': FieldValue.serverTimestamp()});
      } else {
        if (existing.type == TrainingType.oneToOne || existing.isFull) {
          throw Exception('${cover.name} is already booked at that hour. Ask for another cover.');
        }
        tx.update(sessionRef, {
          'clientIds': FieldValue.arrayUnion([r.clientId]),
          'clientNames.${r.clientId}': r.clientName ?? 'Member',
        });
      }
      tx.update(requestRef, update);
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
    await _requests.doc(request.id).update({
      'status': RequestStatus.cancelled.key,
      'history': FieldValue.arrayUnion([_event(actor, 'Cancelled').toMap()]),
    });
  });
}
