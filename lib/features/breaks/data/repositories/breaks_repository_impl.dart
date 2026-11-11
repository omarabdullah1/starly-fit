import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/break_record.dart';
import 'breaks_repository.dart';

/// Firestore-backed break repository.
///
/// Rules: a trainer gets [AppUser.breakMinutesPerDay] minutes split into
/// [AppUser.breakSplits] breaks, never during the first or last working hour.
class BreaksRepositoryImpl implements BreaksRepository {
  BreaksRepositoryImpl({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _breaks => _db.collection(FirestorePaths.breaks);

  CollectionReference<Map<String, dynamic>> get _delegations =>
      _db.collection(FirestorePaths.delegations);

  List<BreakRecord> _map(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(BreakRecord.fromDoc).toList()
        ..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

  @override
  Stream<List<BreakRecord>> watchTrainerDay(String trainerId, String dayKey) => _breaks
      .where('trainerId', isEqualTo: trainerId)
      .where('dayKey', isEqualTo: dayKey)
      .snapshots()
      .map(_map);

  @override
  Stream<List<BreakRecord>> watchBranchDay(String branchId, String dayKey) => _breaks
      .where('branchId', isEqualTo: branchId)
      .where('dayKey', isEqualTo: dayKey)
      .snapshots()
      .map(_map);

  @override
  Future<List<BreakRecord>> fetchBranchRange(String? branchId, String fromDay, String toDay) async {
    Query<Map<String, dynamic>> q = _breaks;
    if (branchId != null) q = q.where('branchId', isEqualTo: branchId);
    q = q
        .where('dayKey', isGreaterThanOrEqualTo: fromDay)
        .where('dayKey', isLessThanOrEqualTo: toDay);
    return _map(await q.get());
  }

  @override
  Future<Result<void>> requestBreak(AppUser trainer, List<BreakRecord> today) => guard(() async {
    final now = DateTime.now();
    final dayKey = DateX.dayKey(now);
    final s = trainer.schedule;
    if (trainer.isOffOn(now, dayKey)) {
      throw Exception('You are off today.');
    }
    if (now.hour < s.startHour || now.hour >= s.endHour) {
      throw Exception('Breaks are only during your working hours.');
    }
    if (now.hour == s.startHour || now.hour == s.endHour - 1) {
      throw Exception('No breaks in the first or last hour of your shift.');
    }
    if (today.any((b) => b.status == BreakStatus.pending || b.status == BreakStatus.active)) {
      throw Exception('You already have a break pending or running.');
    }
    final taken = today.where(
      (b) => b.status == BreakStatus.completed || b.status == BreakStatus.active,
    );
    if (taken.length >= trainer.breakSplits) {
      throw Exception('All ${trainer.breakSplits} breaks used today.');
    }
    final used = taken.fold<int>(0, (acc, b) => acc + b.usedMinutes);
    final remaining = trainer.breakMinutesPerDay - used;
    if (remaining <= 0) throw Exception('No break minutes left today.');

    final record = BreakRecord(
      id: '',
      trainerId: trainer.uid,
      trainerName: trainer.name,
      branchId: trainer.branchId ?? '',
      dayKey: dayKey,
      status: BreakStatus.pending,
      requestedAt: now,
      plannedMinutes: remaining < trainer.minutesPerBreak ? remaining : trainer.minutesPerBreak,
    );
    await _breaks.add(record.toMap());
  });

  @override
  Future<Result<void>> approve(BreakRecord record, AppUser actor) => guard(() async {
    if (record.trainerId == actor.uid) {
      throw Exception('You cannot approve your own break.');
    }
    await _breaks.doc(record.id).update({
      'status': BreakStatus.active.key,
      'decidedById': actor.uid,
      'decidedByName': actor.name,
      'startedAt': FieldValue.serverTimestamp(),
    });
  });

  @override
  Future<Result<void>> reject(BreakRecord record, AppUser actor) => guard(
    () => _breaks.doc(record.id).update({
      'status': BreakStatus.rejected.key,
      'decidedById': actor.uid,
      'decidedByName': actor.name,
    }),
  );

  @override
  Future<Result<void>> end(BreakRecord record) => guard(
    () => _breaks.doc(record.id).update({
      'status': BreakStatus.completed.key,
      'endedAt': FieldValue.serverTimestamp(),
    }),
  );

  @override
  Future<Result<void>> cancel(BreakRecord record) => guard(() => _breaks.doc(record.id).delete());

  // ── Delegations ─────────────────────────────────────────────────

  List<BreakDelegation> _mapD(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(BreakDelegation.fromDoc).where((d) => d.active).toList()
        ..sort((a, b) => b.fromDay.compareTo(a.fromDay));

  @override
  Stream<List<BreakDelegation>> watchDelegations(String branchId) =>
      _delegations.where('branchId', isEqualTo: branchId).snapshots().map(_mapD);

  @override
  Stream<List<BreakDelegation>> watchDelegationsFor(String trainerId) =>
      _delegations.where('delegateId', isEqualTo: trainerId).snapshots().map(_mapD);

  @override
  Future<Result<void>> createDelegation({
    required AppUser actor,
    required AppUser delegate,
    required String fromDay,
    required String toDay,
    String? reason,
  }) => guard(() async {
    final allowed =
        actor.role.isManager ||
        actor.role.isDirector ||
        (actor.role.isAssistant && actor.permissions.delegateBreakApprover);
    if (!allowed) {
      throw Exception('Your manager has not granted this permission.');
    }
    if (toDay.compareTo(fromDay) < 0) {
      throw Exception('End date must be after start date.');
    }
    await _delegations.add(
      BreakDelegation(
        id: '',
        branchId: delegate.branchId ?? actor.branchId ?? '',
        delegateId: delegate.uid,
        delegateName: delegate.name,
        fromDay: fromDay,
        toDay: toDay,
        createdById: actor.uid,
        createdByName: actor.name,
        reason: reason,
      ).toMap(),
    );
  });

  @override
  Future<Result<void>> revokeDelegation(String id) =>
      guard(() => _delegations.doc(id).update({'active': false}));
}
