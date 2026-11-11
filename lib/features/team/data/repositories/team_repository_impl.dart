import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/secondary_auth.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../requests/data/models/app_request.dart';
import '../models/branch.dart';
import 'team_repository.dart';

/// Firestore-backed crew / branch repository.
class TeamRepositoryImpl implements TeamRepository {
  TeamRepositoryImpl({required SecondaryAuth secondaryAuth, FirebaseFirestore? firestore})
    : _secondary = secondaryAuth,
      _db = firestore ?? FirebaseFirestore.instance;

  final SecondaryAuth _secondary;
  final FirebaseFirestore _db;

  static final _crewRoles = UserRole.values.where((r) => r.isCrew).map((r) => r.key).toList();

  CollectionReference<Map<String, dynamic>> get _users => _db.collection(FirestorePaths.users);

  CollectionReference<Map<String, dynamic>> get _branches =>
      _db.collection(FirestorePaths.branches);

  List<AppUser> _mapUsers(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(AppUser.fromDoc).where((u) => u.role.isCrew).toList()..sort((a, b) {
        final r = b.role.rank.compareTo(a.role.rank);
        return r != 0 ? r : a.name.compareTo(b.name);
      });

  @override
  Stream<List<AppUser>> watchBranchCrew(String branchId) => _users
      .where('branchId', isEqualTo: branchId)
      .where('role', whereIn: _crewRoles)
      .snapshots()
      .map(_mapUsers);

  @override
  Stream<List<AppUser>> watchAllCrew() =>
      _users.where('role', whereIn: _crewRoles).snapshots().map(_mapUsers);

  @override
  Future<List<AppUser>> fetchCrew({String? branchId}) async {
    Query<Map<String, dynamic>> q = _users.where('role', whereIn: _crewRoles);
    if (branchId != null) q = q.where('branchId', isEqualTo: branchId);
    return _mapUsers(await q.get());
  }

  @override
  Future<AppUser?> getUser(String uid) async {
    final s = await _users.doc(uid).get();
    return s.exists ? AppUser.fromDoc(s) : null;
  }

  @override
  Stream<AppUser?> watchUser(String uid) =>
      _users.doc(uid).snapshots().map((s) => s.exists ? AppUser.fromDoc(s) : null);

  List<Branch> _mapBranches(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(Branch.fromDoc).toList()..sort((a, b) => a.name.compareTo(b.name));

  @override
  Stream<List<Branch>> watchBranches() => _branches.snapshots().map(_mapBranches);

  @override
  Future<List<Branch>> fetchBranches() async => _mapBranches(await _branches.get());

  @override
  Future<Result<void>> saveBranch(Branch branch) => guard(() async {
    if (branch.id.isEmpty) {
      await _branches.add({...branch.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await _branches.doc(branch.id).set(branch.toMap(), SetOptions(merge: true));
    }
  });

  @override
  Future<Result<AppUser>> createCrew({
    required AppUser actor,
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required Gender gender,
    String? phone,
    String? branchId,
  }) => guard(() async {
    if (role.rank >= actor.role.rank) {
      throw Exception('You can only add roles below yours.');
    }
    final targetBranch = actor.role.isDirector ? branchId : actor.branchId;
    if (targetBranch == null || targetBranch.isEmpty) {
      throw Exception('Select a branch.');
    }
    final branchSnap = await _branches.doc(targetBranch).get();
    final branch = Branch.fromDoc(branchSnap);

    final uid = await _secondary.createAccount(email: email.trim(), password: password);
    final user = AppUser(
      uid: uid,
      role: role,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone == null ? null : PhoneX.normalize(phone),
      gender: gender,
      branchId: targetBranch,
      managerId: role.isManager ? null : branch.managerId,
    );
    final batch = _db.batch();
    batch.set(_users.doc(uid), user.toMap());
    if (role.isManager) {
      batch.update(_branches.doc(targetBranch), {'managerId': uid, 'managerName': user.name});
    }
    await batch.commit();
    return user;
  });

  @override
  Future<Result<void>> updateUser(AppUser user) => guard(() async {
    final data = user.toMap()..remove('createdAt');
    await _users.doc(user.uid).update(data);
  });

  @override
  Future<Result<void>> transfer({
    required AppUser actor,
    required AppUser user,
    required Branch toBranch,
  }) => guard(() async {
    if (!actor.role.isDirector) {
      throw Exception('Only the Fitness Director can transfer crew.');
    }
    final fromBranch = user.branchId;
    final batch = _db.batch();
    batch.update(_users.doc(user.uid), {
      'branchId': toBranch.id,
      'managerId': user.role.isManager ? null : toBranch.managerId,
      'coverTrainerIds': <String>[],
    });
    if (user.role.isManager) {
      if (fromBranch != null) {
        batch.update(_branches.doc(fromBranch), {'managerId': null, 'managerName': null});
      }
      batch.update(_branches.doc(toBranch.id), {'managerId': user.uid, 'managerName': user.name});
    }
    if (user.role.isTrainer) {
      // Members follow their trainer.
      final clients = await _db
          .collection(FirestorePaths.clients)
          .where('trainerId', isEqualTo: user.uid)
          .get();
      for (final c in clients.docs) {
        batch.update(c.reference, {'branchId': toBranch.id});
        final authUid = c.data()['authUid'] as String?;
        if (authUid != null) {
          batch.update(_users.doc(authUid), {'branchId': toBranch.id});
        }
      }
    }
    // Audit record.
    batch.set(_db.collection(FirestorePaths.requests).doc(), {
      'type': RequestType.transfer.key,
      'status': RequestStatus.approved.key,
      'branchId': fromBranch ?? '',
      'createdById': actor.uid,
      'createdByName': actor.name,
      'createdByRole': actor.role.key,
      'createdAt': FieldValue.serverTimestamp(),
      'targetUserId': user.uid,
      'targetUserName': user.name,
      'toBranchId': toBranch.id,
      'toBranchName': toBranch.name,
      'history': [
        RequestEvent(
          byId: actor.uid,
          byName: actor.name,
          role: actor.role.label,
          action: 'Transferred',
          at: DateTime.now(),
        ).toMap(),
      ],
    });
    await batch.commit();
  });
}
