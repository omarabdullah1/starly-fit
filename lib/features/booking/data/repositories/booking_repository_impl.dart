import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../models/training_session.dart';
import 'booking_repository.dart';

/// Firestore-backed booking repository. Every write is a transaction on the
/// deterministic slot document so two members can never over-book a slot.
class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection(FirestorePaths.sessions);

  List<TrainingSession> _sorted(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(TrainingSession.fromDoc).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

  @override
  Stream<List<TrainingSession>> watchTrainerRange(String trainerId, String fromDay, String toDay) =>
      _sessions
          .where('trainerId', isEqualTo: trainerId)
          .where('dayKey', isGreaterThanOrEqualTo: fromDay)
          .where('dayKey', isLessThanOrEqualTo: toDay)
          .snapshots()
          .map(_sorted);

  @override
  Future<TrainingSession?> getSlot(String trainerId, String dayKey, int hour) async {
    final snap = await _sessions.doc(FirestorePaths.sessionId(trainerId, dayKey, hour)).get();
    if (!snap.exists) return null;
    final s = TrainingSession.fromDoc(snap);
    return s.isActive ? s : null;
  }

  @override
  Stream<List<TrainingSession>> watchTrainerSessions(String trainerId) =>
      _sessions.where('trainerId', isEqualTo: trainerId).snapshots().map(_sorted);

  @override
  Stream<List<TrainingSession>> watchClientSessions(String clientId) =>
      _sessions.where('clientIds', arrayContains: clientId).snapshots().map(_sorted);

  @override
  Future<List<TrainingSession>> fetchBranchRange(
    String? branchId,
    String fromDay,
    String toDay,
  ) async {
    Query<Map<String, dynamic>> q = _sessions;
    if (branchId != null) q = q.where('branchId', isEqualTo: branchId);
    q = q
        .where('dayKey', isGreaterThanOrEqualTo: fromDay)
        .where('dayKey', isLessThanOrEqualTo: toDay);
    return _sorted(await q.get());
  }

  @override
  Future<Result<void>> book({
    required AppUser trainer,
    required Client client,
    required String dayKey,
    required int hour,
    required TrainingType type,
  }) => guard(() async {
    if (!client.canBookWith(trainer.uid)) {
      final plan = client.planFor(trainer.uid);
      final pending = plan?.subscriptionStatus.isPending ?? client.subscriptionStatus.isPending;
      throw Exception(
        pending
            ? 'Your subscription with ${trainer.firstName} is awaiting activation.'
            : 'No remaining sessions with ${trainer.firstName}. Please renew first.',
      );
    }
    final day = DateX.parseDay(dayKey);
    final start = DateTime(day.year, day.month, day.day, hour);
    if (start.isBefore(DateTime.now())) {
      throw Exception('This hour has already passed.');
    }
    if (trainer.isOffOn(day, dayKey)) {
      throw Exception('Your trainer is off on this day. Send a request instead.');
    }
    if (!trainer.schedule.hours.contains(hour)) {
      throw Exception('Outside your trainer\'s working hours.');
    }
    // Group plans with this trainer can only open group slots.
    final planType = client.planFor(trainer.uid)?.trainingType ?? client.trainingType;
    final effectiveType = planType == TrainingType.group ? TrainingType.group : type;

    final ref = _sessions.doc(FirestorePaths.sessionId(trainer.uid, dayKey, hour));
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final existing = snap.exists ? TrainingSession.fromDoc(snap) : null;

      if (existing == null || !existing.isActive) {
        final session = TrainingSession(
          id: ref.id,
          trainerId: trainer.uid,
          trainerName: trainer.name,
          branchId: trainer.branchId ?? client.branchId,
          dayKey: dayKey,
          hour: hour,
          type: effectiveType,
          clientIds: [client.id],
          clientNames: {client.id: client.name},
        );
        tx.set(ref, {
          ...session.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': client.id,
        });
        return;
      }

      if (existing.clientIds.contains(client.id)) {
        throw Exception('You already booked this hour.');
      }
      if (existing.type == TrainingType.oneToOne) {
        throw Exception('This hour is reserved for a 1:1 session.');
      }
      if (existing.isFull) {
        throw Exception(
          'This group is full (${TrainingType.groupCapacity}/${TrainingType.groupCapacity}).',
        );
      }
      tx.update(ref, {
        'clientIds': FieldValue.arrayUnion([client.id]),
        'clientNames.${client.id}': client.name,
      });
    });
  });

  @override
  Future<Result<void>> cancel(TrainingSession session, String clientId) => guard(() async {
    if (session.startAt.isBefore(DateTime.now())) {
      throw Exception('Past sessions cannot be cancelled.');
    }
    final ref = _sessions.doc(session.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final current = TrainingSession.fromDoc(snap);
      final remaining = current.clientIds.where((c) => c != clientId).toList();
      if (remaining.isEmpty) {
        tx.delete(ref);
      } else {
        tx.update(ref, {
          'clientIds': FieldValue.arrayRemove([clientId]),
          'clientNames.$clientId': FieldValue.delete(),
        });
      }
    });
  });

  @override
  Future<Result<void>> complete(TrainingSession session, List<String> attendedIds) =>
      guard(() async {
        final batch = _db.batch();
        batch.update(_sessions.doc(session.id), {
          'status': SessionStatus.completed.key,
          'attendedIds': attendedIds,
          'completedAt': FieldValue.serverTimestamp(),
        });
        // Award XP and deduct remaining package sessions for this trainer once per member.
        final tid = session.trainerId;
        for (final id in attendedIds.where((i) => !session.attendedIds.contains(i))) {
          final clientRef = _db.collection(FirestorePaths.clients).doc(id);
          final cSnap = await clientRef.get();
          final client = Client.fromDoc(cSnap);
          final plan = client.planFor(tid);
          final pkg = plan?.packageSessions ?? client.packageSessions;
          final rem = plan?.remainingSessions ?? client.remainingSessions;
          final nextRem = (rem - 1).clamp(0, 999);
          final expired = pkg > 0 && nextRem == 0;
          final syncPrimary = tid == client.trainerId;

          batch.update(clientRef, {
            'sessionsCompleted': FieldValue.increment(1),
            'xp': FieldValue.increment(Client.xpPerSession),
            if (client.coachPlans.containsKey(tid) && pkg > 0)
              'coachPlans.$tid.remainingSessions': nextRem,
            if (client.coachPlans.containsKey(tid) && expired)
              'coachPlans.$tid.subscriptionStatus': SubscriptionStatus.expired.key,
            if (syncPrimary && pkg > 0) 'remainingSessions': nextRem,
            if (syncPrimary && expired) 'subscriptionStatus': SubscriptionStatus.expired.key,
          });
        }
        await batch.commit();
      });
}
