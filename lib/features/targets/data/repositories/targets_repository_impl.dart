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
    await _targets.doc(id).set({
      'branchId': branch.id,
      'branchName': branch.name,
      'year': year,
      'month': month,
      'totalTarget': totalTarget,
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
      tx.set(ref, {
        'branchId': branchId,
        'branchName': branchName,
        'year': year,
        'month': month,
        'trainerTargets': trainerTargets,
        'trainerNames': trainerNames,
        'updatedById': actor.uid,
        'updatedByName': actor.name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  });

  @override
  Future<void> recordRevenue({
    required String branchId,
    required String trainerId,
    required String trainerName,
    required double amount,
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
    await ref.set({
      'branchId': branchId,
      'branchName': branchName,
      'year': now.year,
      'month': now.month,
      'trainerNames': {trainerId: trainerName},
      'trainerAchieved': {trainerId: FieldValue.increment(amount)},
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
