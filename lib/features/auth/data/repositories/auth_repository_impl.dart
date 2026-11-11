import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../models/app_user.dart';
import 'auth_repository.dart';

/// Firebase-backed authentication repository.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection(FirestorePaths.users).doc(uid);

  @override
  Future<Result<AppUser>> signInCrew({required String email, required String password}) => guard(
    () async {
      final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      final user = await _loadProfile(cred.user!.uid);
      if (!user.role.isCrew) {
        await _auth.signOut();
        throw Exception('This is a member account. Use member login.');
      }
      return user;
    },
  );

  @override
  Future<Result<AppUser>> signInMember({required String phone, required String pin}) =>
      guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: PhoneX.memberEmail(phone),
          password: pin,
        );
        final user = await _loadProfile(cred.user!.uid);
        if (user.role.isCrew) {
          await _auth.signOut();
          throw Exception('Crew accounts must use the crew login.');
        }
        return user;
      });

  Future<AppUser> _loadProfile(String uid) async {
    final snap = await _userDoc(uid).get();
    if (!snap.exists) {
      await _auth.signOut();
      throw Exception('No profile found for this account. Contact your gym.');
    }
    final user = AppUser.fromDoc(snap);
    if (!user.active) {
      await _auth.signOut();
      throw Exception('This account is disabled.');
    }
    return user;
  }

  @override
  Future<AppUser?> restoreSession() async {
    final current = _auth.currentUser;
    if (current == null) return null;
    try {
      return await _loadProfile(current.uid);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<AppUser?> watchProfile(String uid) =>
      _userDoc(uid).snapshots().map((s) => s.exists ? AppUser.fromDoc(s) : null);

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<Result<void>> sendPasswordReset(String email) =>
      guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
}
