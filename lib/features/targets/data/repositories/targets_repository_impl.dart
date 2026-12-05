import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../team/data/models/branch.dart';
import '../models/branch_target.dart';
import 'targets_repository.dart';

class TargetsRepositoryImpl implements TargetsRepository {
  TargetsRepositoryImpl({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _configDoc =>
      _db.collection(FirestorePaths.settings).doc('app_config');

  CollectionReference<Map<String, dynamic>> get _targets =>
      _db.collection(FirestorePaths.targets);

  CollectionReference<Map<String, dynamic>> get _comments =>
      _db.collection(FirestorePaths.trainerComments);

  @override
  Stream<GymAppConfig> watchAppConfig() =>
      _configDoc.snapshots().map((s) => s.exists ? GymAppConfig.fromDoc(s) : const GymAppConfig());

  @override
  Future<GymAppConfig> fetchAppConfig() async {
    final s = await _configDoc.get();
    return s.exists ? GymAppConfig.fromDoc(s) : const GymAppConfig();
  }

  @override
  Future<Result<void>> saveAppConfig(GymAppConfig config) =>
      guard(() => _configDoc.set(config.toMap(), SetOptions(merge: true)));

  @override
  Stream<BranchTarget?> watchBranchTarget(String branchId, int year, int month) {
    final id = FirestorePaths.targetId(branchId, year, month);
    return _targets.doc(id).snapshots().map((s) => s.exists ? BranchTarget.fromDoc(s) : null);
  }

  @override
  Stream<List<BranchTarget>> watchMonthTargets(int year, int month) => _targets
      .where('year', isEqualTo: year)
      .where('month', isEqualTo: month)
      .snapshots()
      .map((s) => s.docs.map(BranchTarget.fromDoc).toList());

  @override
  Future<Result<void>> setBranchTarget({
    required Branch branch,
    required int year,
    required int month,
    required double totalTarget,
    required AppUser actor,
  }) => guard(() async {
    if (!actor.role.isDirector) {
      throw Exception('Only the Fitness Director can set branch targets.');
    }
    final id = FirestorePaths.targetId(branch.id, year, month);
    final ev = TargetEvent(
      action: 'branch_target',
      summary: 'Set ${branch.name} monthly target to ${totalTarget.toStringAsFixed(0)} EGP',
      actorId: actor.uid,
      actorName: actor.name,
      actorRole: actor.role.label,
      amount: totalTarget,
      at: DateTime.now(),
    );
    await _targets.doc(id).set({
      'branchId': branch.id,
      'branchName': branch.name,
      'year': year,
      'month': month,
      'totalTarget': totalTarget,
      'events': FieldValue.arrayUnion([ev.toMap()]),
      'updatedById': actor.uid,
      'updatedByName': actor.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  });

  @override
  Future<Result<void>> distributeTrainerTargets({
    required String branchId,
    required String branchName,
    required int year,
    required int month,
    required Map<String, double> trainerTargets,
    required Map<String, String> trainerNames,
    required AppUser actor,
  }) => guard(() async {
    if (actor.role.isAssistant && !actor.permissions.distributeTargets) {
      throw Exception('Your manager has not granted you target distribution permission.');
    }
    final isAssistantProposal = actor.role.isAssistant;
    final id = FirestorePaths.targetId(branchId, year, month);
    final ref = _targets.doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final current = snap.exists ? BranchTarget.fromDoc(snap) : null;
      final sum = trainerTargets.values.fold(0.0, (a, b) => a + b);
      if (current != null && current.totalTarget > 0 && sum > current.totalTarget + 0.01) {
        throw Exception(
          'Distributed total (${sum.toStringAsFixed(0)}) exceeds branch target '
          '(${current.totalTarget.toStringAsFixed(0)}).',
        );
      }

      final activeCount = trainerTargets.values.where((v) => v > 0).length;
      final ev = TargetEvent(
        action: isAssistantProposal ? 'proposed_distribution' : 'distributed',
        summary: isAssistantProposal
            ? '${actor.name} proposed ${sum.toStringAsFixed(0)} EGP across $activeCount staff (awaiting manager confirmation)'
            : '${actor.name} distributed ${sum.toStringAsFixed(0)} EGP across $activeCount staff',
        actorId: actor.uid,
        actorName: actor.name,
        actorRole: actor.role.label,
        amount: sum,
        at: DateTime.now(),
      );

      if (isAssistantProposal) {
        tx.set(ref, {
          'branchId': branchId,
          'branchName': branchName,
          'year': year,
          'month': month,
          'trainerNames': trainerNames,
          'pendingTrainerTargets': trainerTargets,
          'pendingById': actor.uid,
          'pendingByName': actor.name,
          'pendingAt': FieldValue.serverTimestamp(),
          'distributionStatus': 'pending_manager',
          'distributionNote': FieldValue.delete(),
          'events': FieldValue.arrayUnion([ev.toMap()]),
          'updatedById': actor.uid,
          'updatedByName': actor.name,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } else {
        tx.set(ref, {
          'branchId': branchId,
          'branchName': branchName,
          'year': year,
          'month': month,
          'trainerTargets': trainerTargets,
          'trainerNames': trainerNames,
          'distributionStatus': 'approved',
          'pendingTrainerTargets': <String, double>{},
          'pendingById': FieldValue.delete(),
          'pendingByName': FieldValue.delete(),
          'pendingAt': FieldValue.delete(),
          'distributionNote': FieldValue.delete(),
          'events': FieldValue.arrayUnion([ev.toMap()]),
          'updatedById': actor.uid,
          'updatedByName': actor.name,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    });
  });

  @override
  Future<Result<void>> confirmPendingDistribution({
    required BranchTarget target,
    required AppUser manager,
    required bool approve,
    String? note,
  }) => guard(() async {
    if (!manager.role.isManager && !manager.role.isDirector) {
      throw Exception('Only the Fitness Manager or Director can confirm target distribution.');
    }
    if (!target.hasPendingDistribution) {
      throw Exception('No pending distribution to review.');
    }
    final ref = _targets.doc(target.id);
    final sum = target.pendingDistributedTotal;
    final cleanNote = note?.trim();
    final ev = TargetEvent(
      action: approve ? 'confirmed_distribution' : 'declined_distribution',
      summary: approve
          ? '${manager.name} confirmed distribution by ${target.pendingByName ?? 'Assistant'} (${sum.toStringAsFixed(0)} EGP)'
          : '${manager.name} declined distribution by ${target.pendingByName ?? 'Assistant'}'
                '${cleanNote != null && cleanNote.isNotEmpty ? ' · $cleanNote' : ''}',
      actorId: manager.uid,
      actorName: manager.name,
      actorRole: manager.role.label,
      subjectId: target.pendingById,
      amount: sum,
      at: DateTime.now(),
    );

    await ref.update({
      if (approve) 'trainerTargets': target.pendingTrainerTargets,
      'distributionStatus': approve ? 'approved' : 'rejected',
      'pendingTrainerTargets': <String, double>{},
      'pendingById': FieldValue.delete(),
      'pendingByName': FieldValue.delete(),
      'pendingAt': FieldValue.delete(),
      if (cleanNote != null && cleanNote.isNotEmpty)
        'distributionNote': cleanNote
      else
        'distributionNote': FieldValue.delete(),
      'events': FieldValue.arrayUnion([ev.toMap()]),
      'updatedById': manager.uid,
      'updatedByName': manager.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  });

  @override
  Future<void> recordRevenue({
    required String branchId,
    required String trainerId,
    required String trainerName,
    required double amount,
    String? detail,
  }) async {
    if (amount <= 0 || branchId.isEmpty || trainerId.isEmpty) return;
    final now = DateTime.now();
    final id = FirestorePaths.targetId(branchId, now.year, now.month);
    final ref = _targets.doc(id);
    String branchName = 'Branch';
    final bSnap = await _db.collection(FirestorePaths.branches).doc(branchId).get();
    if (bSnap.exists) {
      branchName = (bSnap.data()?['name'] as String?) ?? branchName;
    }
    final ev = TargetEvent(
      action: 'revenue',
      summary: detail ?? '$trainerName collected +${amount.toStringAsFixed(0)} EGP',
      actorId: trainerId,
      actorName: trainerName,
      actorRole: 'Coach',
      subjectId: trainerId,
      amount: amount,
      at: now,
    );
    await ref.set({
      'branchId': branchId,
      'branchName': branchName,
      'year': now.year,
      'month': now.month,
      'trainerNames': {trainerId: trainerName},
      'trainerAchieved': {trainerId: FieldValue.increment(amount)},
      'events': FieldValue.arrayUnion([ev.toMap()]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Stream<List<TrainerComment>> watchTrainerComments(String trainerId) => _comments
      .where('trainerId', isEqualTo: trainerId)
      .snapshots()
      .map((s) {
        final list = s.docs.map(TrainerComment.fromDoc).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<Result<void>> addTrainerComment({
    required AppUser trainer,
    required AppUser author,
    required String text,
  }) => guard(() async {
    if (text.trim().isEmpty) throw Exception('Comment cannot be empty.');
    await _comments.add(
      TrainerComment(
        id: '',
        branchId: trainer.branchId ?? author.branchId ?? '',
        trainerId: trainer.uid,
        authorId: author.uid,
        authorName: author.name,
        authorRole: author.role.label,
        text: text.trim(),
        createdAt: DateTime.now(),
      ).toMap(),
    );
  });

  @override
  Future<void> markCommentsRead(String trainerId) async {
    final unread = await _comments
        .where('trainerId', isEqualTo: trainerId)
        .where('read', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}
