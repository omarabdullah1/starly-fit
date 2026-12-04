import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/firebase/secondary_auth.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../models/body_metric.dart';
import '../models/client.dart';
import '../models/client_note.dart';
import '../models/subscription_package.dart';
import 'clients_repository.dart';

/// Firestore-backed member repository.
class ClientsRepositoryImpl implements ClientsRepository {
  ClientsRepositoryImpl({
    required SecondaryAuth secondaryAuth,
    required TargetsRepository targets,
    FirebaseFirestore? firestore,
  }) : _secondary = secondaryAuth,
       _targets = targets,
       _db = firestore ?? FirebaseFirestore.instance;

  final SecondaryAuth _secondary;
  final TargetsRepository _targets;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _clients => _db.collection(FirestorePaths.clients);

  CollectionReference<Map<String, dynamic>> _metrics(String id) =>
      _clients.doc(id).collection(FirestorePaths.metrics);

  CollectionReference<Map<String, dynamic>> _notes(String id) =>
      _clients.doc(id).collection(FirestorePaths.notes);

  List<Client> _sorted(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map(Client.fromDoc).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  @override
  Stream<List<Client>> watchTrainerClients(String trainerId) =>
      _clients.where('trainerId', isEqualTo: trainerId).snapshots().map(_sorted);

  @override
  Stream<List<Client>> watchBranchClients(String branchId) =>
      _clients.where('branchId', isEqualTo: branchId).snapshots().map(_sorted);

  @override
  Stream<List<Client>> watchAllClients() => _clients.snapshots().map(_sorted);

  @override
  Stream<Client?> watchClient(String clientId) =>
      _clients.doc(clientId).snapshots().map((s) => s.exists ? Client.fromDoc(s) : null);

  @override
  Future<List<Client>> fetchClients({String? branchId}) async {
    final q = branchId == null ? _clients : _clients.where('branchId', isEqualTo: branchId);
    return _sorted(await q.get());
  }

  @override
  Future<Result<String>> createClient(Client draft, AppUser actor, {String? initialPassword}) =>
      guard(() async {
        final phone = PhoneX.normalize(draft.phone);
        final dup = await _clients.where('phone', isEqualTo: phone).limit(1).get();
        if (dup.docs.isNotEmpty) {
          throw Exception('A member with this phone number already exists.');
        }

        final ref = _clients.doc();
        String? authUid;
        if (initialPassword != null && initialPassword.trim().length >= 6) {
          authUid = await _secondary.createAccount(
            email: PhoneX.memberEmail(phone),
            password: initialPassword.trim(),
          );
          await _db.collection(FirestorePaths.users).doc(authUid).set({
            'role': UserRole.client.key,
            'name': draft.name,
            'phone': phone,
            'gender': draft.gender.key,
            'branchId': draft.branchId,
            'trainerId': draft.trainerId,
            'clientId': ref.id,
            'active': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        await ref.set({
          ...draft.toProfileMap(),
          'phone': phone,
          'bmi': BodyMath.bmi(weightKg: draft.weightKg, heightCm: draft.heightCm),
          'authUid': authUid,
          'subscriptionStatus': draft.packageSessions > 0
              ? SubscriptionStatus.active.key
              : SubscriptionStatus.pendingActivation.key,
          'packageSessions': draft.packageSessions,
          'remainingSessions': draft.remainingSessions,
          'packagePrice': draft.packagePrice,
          'discountPct': draft.discountPct,
          'paidAmount': draft.paidAmount,
          'paymentMethod': draft.paymentMethod,
          'qrToken': ref.id,
          'hasTransferRequest': false,
          'xp': 0,
          'sessionsCompleted': 0,
          'metricsCount': 0,
          'createdBy': actor.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (draft.weightKg != null || draft.bodyFatPct != null) {
          await _metrics(ref.id).add(
            BodyMetric(
              id: '',
              date: DateTime.now(),
              weightKg: draft.weightKg,
              heightCm: draft.heightCm,
              bmi: BodyMath.bmi(weightKg: draft.weightKg, heightCm: draft.heightCm),
              bodyFatPct: draft.bodyFatPct,
              muscleMassKg: draft.muscleMassKg,
              notes: 'Registration',
              enteredBy: actor.uid,
              enteredByName: actor.name,
              enteredByRole: actor.role.key,
            ).toMap(),
          );
          await ref.update({'metricsCount': 1, 'lastMetricAt': FieldValue.serverTimestamp()});
        }

        if (draft.paidAmount > 0) {
          await _targets.recordRevenue(
            branchId: draft.branchId,
            trainerId: draft.trainerId,
            trainerName: draft.trainerName ?? actor.name,
            amount: draft.paidAmount,
          );
        }
        return ref.id;
      });

  @override
  Future<Result<void>> updateClient(Client client) => guard(() async {
    await _clients.doc(client.id).update({
      ...client.toProfileMap(),
      'phone': PhoneX.normalize(client.phone),
      'bmi': BodyMath.bmi(weightKg: client.weightKg, heightCm: client.heightCm),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (client.authUid != null) {
      await _db.collection(FirestorePaths.users).doc(client.authUid).update({
        'name': client.name,
        'gender': client.gender.key,
        'trainerId': client.trainerId,
        'branchId': client.branchId,
      });
    }
  });

  @override
  Future<Result<void>> activateSubscription({
    required Client client,
    required AppUser actor,
    required int packageSessions,
    required TrainingType trainingType,
    required double packagePrice,
    required int discountPct,
    required PaymentMethod paymentMethod,
  }) => guard(() async {
    if (discountPct == 15 && !actor.discount15Unlocked && !actor.role.isDirector) {
      throw Exception('15% discount is locked. Request Director approval first.');
    }
    if (!paymentMethod.isAvailable) {
      throw Exception('${paymentMethod.label} is currently unavailable.');
    }
    final paidAmount = GymAppConfig.discounted(packagePrice, discountPct);
    final newRemaining = client.remainingSessions + packageSessions;

    await _clients.doc(client.id).update({
      'subscriptionStatus': SubscriptionStatus.active.key,
      'trainingType': trainingType.key,
      'packageSessions': packageSessions,
      'remainingSessions': newRemaining,
      'packagePrice': packagePrice,
      'discountPct': discountPct,
      'paidAmount': paidAmount,
      'paymentMethod': paymentMethod.key,
      'activatedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _targets.recordRevenue(
      branchId: client.branchId,
      trainerId: client.trainerId,
      trainerName: client.trainerName ?? actor.name,
      amount: paidAmount,
    );
  });

  @override
  Future<Result<void>> confirmSessionCheckIn(Client client, AppUser actor) => guard(() async {
    if (!client.subscriptionStatus.isActive) {
      throw Exception('Member subscription is not active.');
    }
    if (client.packageSessions > 0 && client.remainingSessions <= 0) {
      throw Exception('No remaining sessions in this package.');
    }
    final ref = _clients.doc(client.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final latest = Client.fromDoc(snap);
      final nextRemaining = (latest.remainingSessions - 1).clamp(0, 999);
      tx.update(ref, {
        if (latest.packageSessions > 0) 'remainingSessions': nextRemaining,
        if (latest.packageSessions > 0 && nextRemaining == 0)
          'subscriptionStatus': SubscriptionStatus.expired.key,
        'sessionsCompleted': FieldValue.increment(1),
        'xp': FieldValue.increment(Client.xpPerSession),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  });

  // ── Metrics ─────────────────────────────────────────────────────

  @override
  Stream<List<BodyMetric>> watchMetrics(String clientId) => _metrics(clientId)
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(BodyMetric.fromDoc).toList());

  @override
  Future<List<BodyMetric>> fetchMetrics(String clientId) async {
    final s = await _metrics(clientId).orderBy('date').get();
    return s.docs.map(BodyMetric.fromDoc).toList();
  }

  @override
  Future<Result<void>> saveMetric(
    String clientId,
    BodyMetric metric,
    AppUser actor, {
    bool isNew = true,
  }) => guard(() async {
    final bmi = metric.bmi ?? BodyMath.bmi(weightKg: metric.weightKg, heightCm: metric.heightCm);
    final data = {
      ...metric.toMap(),
      'bmi': bmi,
      if (isNew) 'enteredBy': actor.uid,
      if (isNew) 'enteredByName': actor.name,
      if (isNew) 'enteredByRole': actor.role.key,
      if (!isNew) 'editedBy': actor.uid,
      if (!isNew) 'editedAt': FieldValue.serverTimestamp(),
    };
    final batch = _db.batch();
    final ref = isNew ? _metrics(clientId).doc() : _metrics(clientId).doc(metric.id);
    batch.set(ref, data, SetOptions(merge: !isNew));

    final newest = await _metrics(clientId).orderBy('date', descending: true).limit(1).get();
    final newestDate = newest.docs.isEmpty ? null : FsX.date(newest.docs.first.data()['date']);
    final isLatest =
        newestDate == null ||
        !metric.date.isBefore(newestDate) ||
        (!isNew && newest.docs.first.id == metric.id);
    batch.update(_clients.doc(clientId), {
      if (isLatest)
        ...FsX.compact({
          'weightKg': metric.weightKg,
          'heightCm': metric.heightCm,
          'bmi': bmi,
          'bodyFatPct': metric.bodyFatPct,
          'muscleMassKg': metric.muscleMassKg,
        }),
      if (isNew) 'metricsCount': FieldValue.increment(1),
      if (isNew) 'xp': FieldValue.increment(Client.xpPerMetric),
      'lastMetricAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  });

  @override
  Future<Result<void>> deleteMetric(String clientId, String metricId) => guard(() async {
    final batch = _db.batch();
    batch.delete(_metrics(clientId).doc(metricId));
    batch.update(_clients.doc(clientId), {'metricsCount': FieldValue.increment(-1)});
    await batch.commit();
  });

  // ── Notes ───────────────────────────────────────────────────────

  @override
  Stream<List<ClientNote>> watchNotes(String clientId) => _notes(clientId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(ClientNote.fromDoc).toList());

  @override
  Future<Result<void>> addNote(String clientId, ClientNote note) =>
      guard(() => _notes(clientId).add(note.toMap()));

  @override
  Future<Result<void>> deleteNote(String clientId, String noteId) =>
      guard(() => _notes(clientId).doc(noteId).delete());
}
