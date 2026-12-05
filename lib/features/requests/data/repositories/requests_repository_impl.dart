import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/stream_x.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../booking/data/models/training_session.dart';
import '../../../breaks/data/models/break_record.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../models/app_request.dart';
import '../models/request_policy.dart';
import 'requests_repository.dart';

/// Firestore-backed approval workflow repository.
class RequestsRepositoryImpl implements RequestsRepository {
  RequestsRepositoryImpl({
    required TargetsRepository targets,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _targets = targets,
       _db = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final TargetsRepository _targets;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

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
      sessionType: (client.planFor(trainer.uid)?.trainingType ?? client.trainingType) == TrainingType.group
          ? TrainingType.group.key
          : type.key,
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
  Future<Result<void>> createCoachJoinRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required TrainingType trainingType,
    String? note,
  }) => guard(() async {
    final existing = await _requests
        .where('createdById', isEqualTo: actor.uid)
        .where('trainerId', isEqualTo: trainer.uid)
        .get();
    final hasPending = existing.docs
        .map(AppRequest.fromDoc)
        .any((r) => r.type == RequestType.coachJoin && r.status.isPending);
    if (hasPending) {
      throw Exception('You already have a pending join request with ${trainer.name}.');
    }

    final existingPlan = client.planFor(trainer.uid);
    if (existingPlan != null &&
        existingPlan.subscriptionStatus == SubscriptionStatus.active &&
        existingPlan.remainingSessions > 0) {
      throw Exception('You already have an active plan with ${trainer.name}.');
    }

    final request = AppRequest(
      id: '',
      type: RequestType.coachJoin,
      status: RequestStatus.pendingTrainer,
      branchId: trainer.branchId ?? client.branchId,
      createdById: actor.uid,
      createdByName: client.name,
      createdByRole: actor.role.key,
      createdAt: DateTime.now(),
      trainerId: trainer.uid,
      trainerName: trainer.name,
      clientId: client.id,
      clientName: client.name,
      sessionType: trainingType.key,
      coachAccepted: false,
      reason: note,
      history: [_event(actor, 'Requested to join ${trainer.name}', note)],
      participantIds: [actor.uid, trainer.uid],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> submitJoinPayment({
    required AppRequest request,
    required AppUser actor,
    required PaymentMethod paymentMethod,
    Uint8List? receiptBytes,
  }) => guard(() async {
    if (request.type != RequestType.coachJoin ||
        request.status != RequestStatus.pendingMember ||
        !request.coachAccepted) {
      throw Exception('This join request is not awaiting payment selection.');
    }
    if (request.createdById != actor.uid) {
      throw Exception('Only the member can select the payment method.');
    }
    if (!paymentMethod.isAvailable) {
      throw Exception('${paymentMethod.label} is unavailable right now.');
    }
    if (paymentMethod == PaymentMethod.instapay && receiptBytes == null) {
      throw Exception('Please upload your InstaPay transfer screenshot.');
    }

    String? receiptUrl;
    if (paymentMethod == PaymentMethod.instapay && receiptBytes != null) {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storageRef = _storage.ref('renewal_receipts/${request.clientId ?? actor.uid}/$ts.jpg');
      await storageRef.putData(receiptBytes, SettableMetadata(contentType: 'image/jpeg'));
      receiptUrl = await storageRef.getDownloadURL();
    }

    await _requests.doc(request.id).update(
      _update(
        actor,
        RequestStatus.pendingTrainer,
        'Selected ${paymentMethod.label} payment',
        null,
        extra: {
          'paymentMethod': paymentMethod.key,
          'receiptUrl': ?receiptUrl,
        },
      ),
    );
  });

  @override
  Future<Result<void>> createRenewalRequest({
    required Client client,
    required AppUser actor,
    required int packageSessions,
    required double packagePrice,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
    Uint8List? receiptBytes,
    String? note,
  }) => guard(() async {
    if (!paymentMethod.isAvailable) {
      throw Exception('${paymentMethod.label} is currently unavailable.');
    }
    if (paymentMethod == PaymentMethod.instapay && receiptBytes == null) {
      throw Exception('Please upload your InstaPay transfer screenshot.');
    }

    final targetTrainerId = (trainerId ?? client.trainerId).trim();
    if (targetTrainerId.isEmpty) {
      throw Exception('Pick a coach to renew with.');
    }
    final existingPlan = client.planFor(targetTrainerId);
    final targetTrainerName = trainerName ?? existingPlan?.trainerName ?? client.trainerName;
    final targetTrainingType = existingPlan?.trainingType ?? client.trainingType;

    String? receiptUrl;
    if (paymentMethod == PaymentMethod.instapay && receiptBytes != null) {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storageRef = _storage.ref('renewal_receipts/${client.id}/$ts.jpg');
      await storageRef.putData(receiptBytes, SettableMetadata(contentType: 'image/jpeg'));
      receiptUrl = await storageRef.getDownloadURL();
    }

    final request = AppRequest(
      id: '',
      type: RequestType.subscriptionRenewal,
      status: RequestStatus.pendingTrainer,
      branchId: client.branchId,
      createdById: actor.uid,
      createdByName: client.name,
      createdByRole: actor.role.key,
      createdAt: DateTime.now(),
      trainerId: targetTrainerId,
      trainerName: targetTrainerName,
      clientId: client.id,
      clientName: client.name,
      sessionType: targetTrainingType.key,
      packageSessions: packageSessions,
      packagePrice: packagePrice,
      discountPct: 0,
      finalAmount: packagePrice,
      paymentMethod: paymentMethod.key,
      receiptUrl: receiptUrl,
      reason: note,
      history: [_event(actor, 'Requested renewal (${paymentMethod.label})', note)],
      participantIds: [actor.uid, targetTrainerId],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> createDiscountUnlockRequest({
    required AppUser trainer,
    Client? client,
    String? reason,
  }) => guard(() async {
    if (trainer.discount15Unlocked) {
      throw Exception('15% discount is already unlocked for you.');
    }
    final request = AppRequest(
      id: '',
      type: RequestType.discountUnlock,
      status: RequestStatus.pendingDirector,
      branchId: trainer.branchId ?? '',
      createdById: trainer.uid,
      createdByName: trainer.name,
      createdByRole: trainer.role.key,
      createdAt: DateTime.now(),
      trainerId: trainer.uid,
      trainerName: trainer.name,
      clientId: client?.id,
      clientName: client?.name,
      reason: reason?.trim().isEmpty == true ? 'Requesting 15% discount permission' : reason,
      history: [_event(trainer, 'Requested 15% discount unlock', reason)],
      participantIds: [trainer.uid],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> createClientTransferRequest({
    required Client client,
    required AppUser fromTrainer,
    required AppUser toTrainer,
    required AppUser actor,
    required bool permanent,
    String? fromDay,
    String? toDay,
    required String reason,
  }) => guard(() async {
    if (reason.trim().isEmpty) {
      throw Exception('Please provide transfer reasons.');
    }
    if (fromTrainer.uid == toTrainer.uid) {
      throw Exception('Pick a different destination trainer.');
    }
    final reqRef = _requests.doc();
    final request = AppRequest(
      id: reqRef.id,
      type: RequestType.clientTransfer,
      status: RequestStatus.pendingManager,
      branchId: client.branchId,
      createdById: actor.uid,
      createdByName: actor.name,
      createdByRole: actor.role.key,
      createdAt: DateTime.now(),
      trainerId: fromTrainer.uid,
      trainerName: fromTrainer.name,
      toTrainerId: toTrainer.uid,
      toTrainerName: toTrainer.name,
      clientId: client.id,
      clientName: client.name,
      transferPermanent: permanent,
      transferSessions: client.remainingSessions,
      fromDay: permanent ? null : fromDay,
      toDay: permanent ? null : (toDay ?? fromDay),
      reason: reason.trim(),
      history: [_event(actor, 'Requested member transfer', reason)],
      participantIds: {actor.uid, fromTrainer.uid, toTrainer.uid}.toList(),
    );
    final batch = _db.batch();
    batch.set(reqRef, request.toMap());
    batch.update(_db.collection(FirestorePaths.clients).doc(client.id), {
      'hasTransferRequest': true,
      'pendingTransferReason': reason.trim(),
    });
    await batch.commit();
  });

  @override
  Future<Result<void>> createScheduleChangeRequest({
    required AppUser trainer,
    required WorkSchedule requested,
    required String reason,
  }) => guard(() async {
    if (reason.trim().isEmpty) throw Exception('Reason is required.');
    final request = AppRequest(
      id: '',
      type: RequestType.scheduleChange,
      status: RequestStatus.pendingAssistant,
      branchId: trainer.branchId ?? '',
      createdById: trainer.uid,
      createdByName: trainer.name,
      createdByRole: trainer.role.key,
      createdAt: DateTime.now(),
      trainerId: trainer.uid,
      trainerName: trainer.name,
      requestedShift: requested.shiftType.key,
      requestedStartHour: requested.startHour,
      requestedEndHour: requested.endHour,
      requestedDays: requested.days,
      reason: reason.trim(),
      history: [_event(trainer, 'Requested shift change', reason)],
      participantIds: [trainer.uid],
    );
    await _requests.add(request.toMap());
  });

  @override
  Future<Result<void>> decide({
    required AppRequest request,
    required AppUser actor,
    required bool approve,
    AppUser? coverTrainer,
    int? packageSessions,
    double? packagePrice,
    int? discountPct,
    String? note,
  }) => guard(() async {
    if (!RequestPolicy.canAct(request, actor)) {
      throw Exception('You cannot act on this request.');
    }
    if (request.type == RequestType.offDayBooking) {
      await _decideOffDay(request, actor, approve, coverTrainer, note);
      return;
    }
    if (request.type == RequestType.coachJoin) {
      await _decideCoachJoin(
        request,
        actor,
        approve,
        packageSessions: packageSessions ?? request.packageSessions,
        packagePrice: packagePrice ?? request.packagePrice,
        discountPct: discountPct ?? request.discountPct,
        note: note,
      );
      return;
    }
    if (request.type == RequestType.subscriptionRenewal) {
      await _decideRenewal(request, actor, approve, discountPct ?? request.discountPct, note);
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

    if (request.type == RequestType.leave && next == RequestStatus.approved) {
      await _finalizeLeave(request, ref, update, actor);
    } else if (request.type == RequestType.discountUnlock && next == RequestStatus.approved) {
      final batch = _db.batch();
      batch.update(ref, update);
      batch.update(_db.collection(FirestorePaths.users).doc(request.createdById), {
        'discount15Unlocked': true,
      });
      await batch.commit();
    } else if (request.type == RequestType.clientTransfer) {
      await _finalizeClientTransfer(request, ref, update, approve);
    } else if (request.type == RequestType.scheduleChange && next == RequestStatus.approved) {
      final batch = _db.batch();
      batch.update(ref, update);
      batch.update(_db.collection(FirestorePaths.users).doc(request.trainerId!), {
        'schedule': WorkSchedule(
          days: request.requestedDays.isEmpty ? const [1, 2, 3, 4, 6, 7] : request.requestedDays,
          shiftType: ShiftType.fromKey(request.requestedShift),
          startHour: request.requestedStartHour ?? 6,
          endHour: request.requestedEndHour ?? 15,
        ).toMap(),
      });
      await batch.commit();
    } else {
      await ref.update(update);
    }
  });

  @override
  Future<Result<void>> convertInstaPayToCash({
    required AppRequest request,
    required AppUser director,
    String? note,
  }) => guard(() async {
    if (!RequestPolicy.canConvertInstaPayToCash(request, director)) {
      throw Exception('Only the Fitness Director can reject InstaPay and convert to Cash.');
    }
    await _requests.doc(request.id).update(
      _update(
        director,
        RequestStatus.pendingTrainer,
        'InstaPay rejected · converted to Cash',
        note ?? 'Converted to Cash payment by Director.',
        extra: {'paymentMethod': PaymentMethod.cash.key, 'convertedToCash': true},
      ),
    );
  });

  Future<void> _decideCoachJoin(
    AppRequest r,
    AppUser actor,
    bool approve, {
    int? packageSessions,
    double? packagePrice,
    required int discountPct,
    String? note,
  }) async {
    final ref = _requests.doc(r.id);
    if (!approve) {
      await ref.update(
        _update(
          actor,
          RequestStatus.rejected,
          'Rejected',
          note,
          rejectReason: note ?? (r.coachAccepted ? 'Payment declined.' : 'Join request declined.'),
        ),
      );
      return;
    }

    if (discountPct == 15 && !actor.discount15Unlocked && !actor.role.isDirector) {
      throw Exception('15% discount is locked. Ask the Director to unlock it first.');
    }

    if (!r.coachAccepted) {
      // Stage 1: Coach accepts member and assigns package + discount; member selects payment next.
      final sessions = packageSessions ?? 0;
      final basePrice = packagePrice ?? 0;
      if (sessions <= 0 || basePrice <= 0) {
        throw Exception('Select a session package before accepting.');
      }
      final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
      await ref.update(
        _update(
          actor,
          RequestStatus.pendingMember,
          'Accepted ($sessions sessions${discountPct > 0 ? ' · -$discountPct%' : ''})',
          note,
          extra: {
            'coachAccepted': true,
            'packageSessions': sessions,
            'packagePrice': basePrice,
            'discountPct': discountPct,
            'finalAmount': finalAmount,
          },
        ),
      );
      return;
    }

    // Stage 2: Member has submitted payment method; coach confirms & activates plan.
    final sessions = packageSessions ?? r.packageSessions ?? 0;
    final basePrice = packagePrice ?? r.packagePrice ?? 0;
    final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
    final tid = r.trainerId ?? actor.uid;
    final tname = r.trainerName ?? actor.name;
    final paymentKey = r.paymentMethod ?? PaymentMethod.cash.key;
    final clientRef = _db.collection(FirestorePaths.clients).doc(r.clientId!);

    await _db.runTransaction((tx) async {
      final cSnap = await tx.get(clientRef);
      final client = Client.fromDoc(cSnap);
      final existingPlan = client.planFor(tid);
      final trainingType = TrainingType.fromKey(r.sessionType);
      final newRemaining = (existingPlan?.remainingSessions ?? 0) + sessions;
      final isPrimary =
          client.trainerId.isEmpty ||
          client.trainerId == tid ||
          client.subscriptionStatus != SubscriptionStatus.active;

      final planMap = {
        'trainerId': tid,
        'trainerName': tname,
        'branchId': r.branchId,
        'subscriptionStatus': SubscriptionStatus.active.key,
        'trainingType': trainingType.key,
        'packageSessions': sessions,
        'remainingSessions': newRemaining,
        'packagePrice': basePrice,
        'discountPct': discountPct,
        'paidAmount': finalAmount,
        'paymentMethod': paymentKey,
        'activatedAt': FieldValue.serverTimestamp(),
      };

      tx.update(clientRef, {
        'trainerIds': FieldValue.arrayUnion([tid]),
        'coachPlans.$tid': planMap,
        if (isPrimary) ...{
          'trainerId': tid,
          'trainerName': tname,
          'trainingType': trainingType.key,
          'subscriptionStatus': SubscriptionStatus.active.key,
          'packageSessions': sessions,
          'remainingSessions': newRemaining,
          'packagePrice': basePrice,
          'discountPct': discountPct,
          'paidAmount': finalAmount,
          'paymentMethod': paymentKey,
          'activatedAt': FieldValue.serverTimestamp(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(
        ref,
        _update(
          actor,
          RequestStatus.approved,
          'Confirmed payment${discountPct > 0 ? ' (-$discountPct%)' : ''}',
          note,
          extra: {'discountPct': discountPct, 'finalAmount': finalAmount},
        ),
      );
    });

    await _targets.recordRevenue(
      branchId: r.branchId,
      trainerId: tid,
      trainerName: tname,
      amount: finalAmount,
      detail:
          'Joined ${r.clientName ?? 'Member'} · $sessions sessions'
          '${discountPct > 0 ? ' (-$discountPct%)' : ''}'
          ' · ${paymentKey.toUpperCase()}',
    );
  }

  Future<void> _decideRenewal(
    AppRequest r,
    AppUser actor,
    bool approve,
    int discountPct,
    String? note,
  ) async {
    final ref = _requests.doc(r.id);
    if (!approve) {
      await ref.update(
        _update(
          actor,
          RequestStatus.rejected,
          'Rejected',
          note,
          rejectReason: note ?? 'Renewal declined.',
        ),
      );
      return;
    }

    if (discountPct == 15 && !actor.discount15Unlocked && !actor.role.isDirector) {
      throw Exception('15% discount is locked. Ask the Director to unlock it first.');
    }

    final basePrice = r.packagePrice ?? 0;
    final finalAmount = GymAppConfig.discounted(basePrice, discountPct);
    final sessions = r.packageSessions ?? 0;
    final tid = r.trainerId ?? actor.uid;
    final tname = r.trainerName ?? actor.name;
    final paymentKey = r.paymentMethod ?? PaymentMethod.cash.key;

    final clientRef = _db.collection(FirestorePaths.clients).doc(r.clientId!);
    await _db.runTransaction((tx) async {
      final cSnap = await tx.get(clientRef);
      final client = Client.fromDoc(cSnap);
      final existingPlan = client.planFor(tid);
      final newRemaining = (existingPlan?.remainingSessions ?? 0) + sessions;
      final trainingType = existingPlan?.trainingType ?? TrainingType.fromKey(r.sessionType);
      final isPrimary = client.trainerId.isEmpty || client.trainerId == tid;

      final planMap = {
        'trainerId': tid,
        'trainerName': tname,
        'branchId': r.branchId,
        'subscriptionStatus': SubscriptionStatus.active.key,
        'trainingType': trainingType.key,
        'packageSessions': sessions,
        'remainingSessions': newRemaining,
        'packagePrice': basePrice,
        'discountPct': discountPct,
        'paidAmount': finalAmount,
        'paymentMethod': paymentKey,
        'activatedAt': FieldValue.serverTimestamp(),
      };

      tx.update(clientRef, {
        'trainerIds': FieldValue.arrayUnion([tid]),
        'coachPlans.$tid': planMap,
        if (isPrimary) ...{
          'subscriptionStatus': SubscriptionStatus.active.key,
          'packageSessions': sessions,
          'remainingSessions': newRemaining,
          'packagePrice': basePrice,
          'discountPct': discountPct,
          'paidAmount': finalAmount,
          'paymentMethod': paymentKey,
          'activatedAt': FieldValue.serverTimestamp(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(
        ref,
        _update(
          actor,
          RequestStatus.approved,
          'Confirmed renewal${discountPct > 0 ? ' (-$discountPct%)' : ''}',
          note,
          extra: {'discountPct': discountPct, 'finalAmount': finalAmount},
        ),
      );
    });

    await _targets.recordRevenue(
      branchId: r.branchId,
      trainerId: tid,
      trainerName: tname,
      amount: finalAmount,
      detail:
          'Renewal ${r.clientName ?? 'Member'} · $sessions sessions'
          '${discountPct > 0 ? ' (-$discountPct%)' : ''}'
          ' · ${paymentKey.toUpperCase()}',
    );
  }

  Future<void> _finalizeClientTransfer(
    AppRequest r,
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> update,
    bool approve,
  ) async {
    final clientRef = _db.collection(FirestorePaths.clients).doc(r.clientId!);
    final cSnap = await clientRef.get();
    final batch = _db.batch();
    batch.update(ref, update);

    final clientUpdate = <String, dynamic>{
      'hasTransferRequest': false,
      'pendingTransferReason': FieldValue.delete(),
    };
    if (approve && cSnap.exists && r.toTrainerId != null) {
      final client = Client.fromDoc(cSnap);
      final fromId = r.trainerId ?? client.trainerId;
      final toId = r.toTrainerId!;
      final toName = r.toTrainerName ?? '';
      final fromPlan = client.planFor(fromId);
      final updatedIds = {
        ...client.allTrainerIds.where((id) => id != fromId),
        toId,
      }.toList();

      clientUpdate['trainerIds'] = updatedIds;
      if (client.trainerId == fromId || client.trainerId.isEmpty) {
        clientUpdate['trainerId'] = toId;
        clientUpdate['trainerName'] = toName;
      }
      if (fromPlan != null) {
        clientUpdate['coachPlans.$toId'] = {
          ...fromPlan.toMap(),
          'trainerId': toId,
          'trainerName': toName,
        };
        if (fromId.isNotEmpty && fromId != toId) {
          clientUpdate['coachPlans.$fromId'] = FieldValue.delete();
        }
      }

      final authUid = FsX.strOrNull(cSnap.data()?['authUid']);
      if (authUid != null && (client.trainerId == fromId || client.trainerId.isEmpty)) {
        batch.update(_db.collection(FirestorePaths.users).doc(authUid), {'trainerId': toId});
      }
    }
    batch.update(clientRef, clientUpdate);
    await batch.commit();
  }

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
    if (request.type == RequestType.clientTransfer && request.clientId != null) {
      final batch = _db.batch();
      batch.update(ref, update);
      batch.update(_db.collection(FirestorePaths.clients).doc(request.clientId!), {
        'hasTransferRequest': false,
        'pendingTransferReason': FieldValue.delete(),
      });
      await batch.commit();
      return;
    }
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
