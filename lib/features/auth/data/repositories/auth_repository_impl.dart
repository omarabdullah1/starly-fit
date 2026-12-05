import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../../../clients/data/models/body_metric.dart';
import '../../../clients/data/models/client.dart';
import '../../../requests/data/models/app_request.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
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
  Future<Result<AppUser>> signInMember({required String phone, required String password}) =>
      guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
          email: PhoneX.memberEmail(phone),
          password: password,
        );
        final user = await _loadProfile(cred.user!.uid);
        if (user.role.isCrew) {
          await _auth.signOut();
          throw Exception('Crew accounts must use the crew login.');
        }
        return user;
      });

  @override
  Future<Result<AppUser>> registerMemberViaQr({
    required String trainerId,
    required String branchId,
    required String name,
    required String phone,
    required String password,
    required Gender gender,
    int? age,
    double? heightCm,
    double? weightKg,
    String? goal,
    TrainingType trainingType = TrainingType.oneToOne,
  }) => guard(() async {
    final normalizedPhone = PhoneX.normalize(phone);
    final email = PhoneX.memberEmail(normalizedPhone);

    // Create auth account first so Firestore rules see the signed-in user.
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final uid = cred.user!.uid;

    try {
      final trainerSnap = await _userDoc(trainerId).get();
      if (!trainerSnap.exists) {
        throw Exception('Coach QR code is invalid.');
      }
      final trainer = AppUser.fromDoc(trainerSnap);
      if (!trainer.role.isTrainer) {
        throw Exception('Scanned QR does not belong to a trainer.');
      }
      final resolvedBranch = branchId.isNotEmpty ? branchId : (trainer.branchId ?? '');

      final clientRef = _db.collection(FirestorePaths.clients).doc();
      final reqRef = _db.collection(FirestorePaths.requests).doc();
      final bmi = BodyMath.bmi(weightKg: weightKg, heightCm: heightCm);
      final user = AppUser(
        uid: uid,
        role: UserRole.client,
        name: name.trim(),
        phone: normalizedPhone,
        gender: gender,
        branchId: resolvedBranch,
        trainerId: trainer.uid,
        clientId: clientRef.id,
        active: true,
      );

      final batch = _db.batch();
      batch.set(_userDoc(uid), user.toMap());
      batch.set(
        clientRef,
        FsX.compact({
          'name': name.trim(),
          'phone': normalizedPhone,
          'trainerId': trainer.uid,
          'trainerName': trainer.name,
          'trainerIds': const <String>[],
          'coachPlans': const <String, dynamic>{},
          'branchId': resolvedBranch,
          'age': age,
          'gender': gender.key,
          'heightCm': heightCm,
          'weightKg': weightKg,
          'bmi': bmi,
          'trainingType': trainingType.key,
          'goal': goal?.trim().isEmpty == true ? null : goal?.trim(),
          'authUid': uid,
          'subscriptionStatus': SubscriptionStatus.pendingActivation.key,
          'packageSessions': 0,
          'remainingSessions': 0,
          'packagePrice': 0,
          'discountPct': 0,
          'paidAmount': 0,
          'qrToken': clientRef.id,
          'hasTransferRequest': false,
          'xp': 0,
          'sessionsCompleted': 0,
          'metricsCount': weightKg != null ? 1 : 0,
          if (weightKg != null) 'lastMetricAt': FieldValue.serverTimestamp(),
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
        }),
      );
      batch.set(
        reqRef,
        AppRequest(
          id: reqRef.id,
          type: RequestType.coachJoin,
          status: RequestStatus.pendingTrainer,
          branchId: resolvedBranch,
          createdById: uid,
          createdByName: name.trim(),
          createdByRole: UserRole.client.key,
          createdAt: DateTime.now(),
          trainerId: trainer.uid,
          trainerName: trainer.name,
          clientId: clientRef.id,
          clientName: name.trim(),
          sessionType: trainingType.key,
          coachAccepted: false,
          history: [
            RequestEvent(
              byId: uid,
              byName: name.trim(),
              role: UserRole.client.label,
              action: 'Requested to join coach',
              at: DateTime.now(),
            ),
          ],
          participantIds: [uid, trainer.uid],
        ).toMap(),
      );
      if (weightKg != null) {
        batch.set(
          clientRef.collection(FirestorePaths.metrics).doc(),
          BodyMetric(
            id: '',
            date: DateTime.now(),
            weightKg: weightKg,
            heightCm: heightCm,
            bmi: bmi,
            notes: 'QR Registration',
            enteredBy: uid,
            enteredByName: name.trim(),
            enteredByRole: UserRole.client.key,
          ).toMap(),
        );
      }
      await batch.commit();
      return user;
    } catch (e) {
      await cred.user?.delete().catchError((_) {});
      await _auth.signOut();
      rethrow;
    }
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
