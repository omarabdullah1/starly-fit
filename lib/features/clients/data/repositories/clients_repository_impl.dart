import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/firebase/secondary_auth.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/stream_x.dart';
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

  List<Client> _sorted(Iterable<Client> items) {
    final map = {for (final c in items) c.id: c};
    final list = map.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Stream<List<Client>> watchTrainerClients(String trainerId) => StreamX.combineAll([
    _clients.where('trainerIds', arrayContains: trainerId).snapshots().map(
      (s) => s.docs.map(Client.fromDoc).toList(),
    ),
    _clients.where('trainerId', isEqualTo: trainerId).snapshots().map(
      (s) => s.docs.map(Client.fromDoc).toList(),
    ),
  ]).map((lists) => _sorted(lists.expand((l) => l)));

  @override
  Stream<List<Client>> watchBranchClients(String branchId) => _clients
      .where('branchId', isEqualTo: branchId)
      .snapshots()
      .map((s) => _sorted(s.docs.map(Client.fromDoc)));

  @override
  Stream<List<Client>> watchAllClients() =>
      _clients.snapshots().map((s) => _sorted(s.docs.map(Client.fromDoc)));

  @override
  Stream<Client?> watchClient(String clientId) =>
      _clients.doc(clientId).snapshots().map((s) => s.exists ? Client.fromDoc(s) : null);

  @override
  Future<List<Client>> fetchClients({String? branchId}) async {
    final q = branchId == null ? _clients : _clients.where('branchId', isEqualTo: branchId);
    final s = await q.get();
    return _sorted(s.docs.map(Client.fromDoc));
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

        final isActive = draft.packageSessions > 0;
        final initialPlan = CoachSubscription(
          trainerId: draft.trainerId,
          trainerName: draft.trainerName,
          branchId: draft.branchId,
          subscriptionStatus: isActive
              ? SubscriptionStatus.active
              : SubscriptionStatus.pendingActivation,
          trainingType: draft.trainingType,
          packageSessions: draft.packageSessions,
          remainingSessions: draft.remainingSessions,
          packagePrice: draft.packagePrice,
          discountPct: draft.discountPct,
          paidAmount: draft.paidAmount,
          paymentMethod: draft.paymentMethod,
          activatedAt: isActive ? DateTime.now() : null,
        );

        await ref.set({
          ...draft.toProfileMap(),
          'phone': phone,
          'bmi': BodyMath.bmi(weightKg: draft.weightKg, heightCm: draft.heightCm),
          'authUid': authUid,
          'trainerIds': [if (draft.trainerId.isNotEmpty) draft.trainerId],
          'coachPlans': {if (draft.trainerId.isNotEmpty) draft.trainerId: initialPlan.toMap()},
          'subscriptionStatus': initialPlan.subscriptionStatus.key,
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
            detail:
                'New member ${draft.name} · ${draft.packageSessions} sessions'
                '${draft.discountPct > 0 ? ' (-${draft.discountPct}%)' : ''}'
                ' · ${(draft.paymentMethod ?? 'cash').toUpperCase()}',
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
      if (client.trainerId.isNotEmpty) 'trainerIds': FieldValue.arrayUnion([client.trainerId]),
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
    String? trainerId,
    String? trainerName,
  }) => guard(() async {
    if (discountPct == 15 && !actor.discount15Unlocked && !actor.role.isDirector) {
      throw Exception('15% discount is locked. Request Director approval first.');
    }
    if (!paymentMethod.isAvailable) {
      throw Exception('${paymentMethod.label} is currently unavailable.');
    }
    final tid = trainerId ?? (actor.role.isTrainer ? actor.uid : client.trainerId);
    final tName =
        trainerName ?? (actor.role.isTrainer ? actor.name : (client.trainerName ?? actor.name));
    final paidAmount = GymAppConfig.discounted(packagePrice, discountPct);
    final existingPlan = client.planFor(tid);
    final newRemaining = (existingPlan?.remainingSessions ?? 0) + packageSessions;
    final syncPrimary = tid == client.trainerId || client.trainerId.isEmpty;

    final plan = CoachSubscription(
      trainerId: tid,
      trainerName: tName,
      branchId: client.branchId,
      subscriptionStatus: SubscriptionStatus.active,
      trainingType: trainingType,
      packageSessions: packageSessions,
      remainingSessions: newRemaining,
      packagePrice: packagePrice,
      discountPct: discountPct,
      paidAmount: paidAmount,
      paymentMethod: paymentMethod.key,
      activatedAt: DateTime.now(),
    );

    await _clients.doc(client.id).update({
      'trainerIds': FieldValue.arrayUnion([tid]),
      'coachPlans.$tid': plan.toMap(),
      if (syncPrimary) ...{
        'trainerId': tid,
        'trainerName': tName,
        'subscriptionStatus': SubscriptionStatus.active.key,
        'trainingType': trainingType.key,
        'packageSessions': packageSessions,
        'remainingSessions': newRemaining,
        'packagePrice': packagePrice,
        'discountPct': discountPct,
        'paidAmount': paidAmount,
        'paymentMethod': paymentMethod.key,
        'activatedAt': FieldValue.serverTimestamp(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _targets.recordRevenue(
      branchId: client.branchId,
      trainerId: tid,
      trainerName: tName,
      amount: paidAmount,
      detail:
          'Activated ${client.name} · $packageSessions sessions'
          '${discountPct > 0 ? ' (-$discountPct%)' : ''}'
          ' · ${paymentMethod.key.toUpperCase()}',
    );
  });

  @override
  Future<Result<void>> confirmSessionCheckIn(Client client, AppUser actor, {String? trainerId}) =>
      guard(() async {
        final tid = trainerId ?? (actor.role.isTrainer ? actor.uid : client.trainerId);
        final ref = _clients.doc(client.id);
        await _db.runTransaction((tx) async {
          final snap = await tx.get(ref);
          final latest = Client.fromDoc(snap);
          final plan = latest.planFor(tid);
          final status = plan?.subscriptionStatus ?? latest.subscriptionStatus;
          final pkg = plan?.packageSessions ?? latest.packageSessions;
          final rem = plan?.remainingSessions ?? latest.remainingSessions;

          if (!status.isActive) {
            throw Exception('Member subscription with this coach is not active.');
          }
          if (pkg > 0 && rem <= 0) {
            throw Exception('No remaining sessions in this package.');
          }

          final nextRem = (rem - 1).clamp(0, 999);
          final expired = pkg > 0 && nextRem == 0;
          final syncPrimary = tid == latest.trainerId;

          tx.update(ref, {
            if (latest.coachPlans.containsKey(tid) && pkg > 0)
              'coachPlans.$tid.remainingSessions': nextRem,
            if (latest.coachPlans.containsKey(tid) && expired)
              'coachPlans.$tid.subscriptionStatus': SubscriptionStatus.expired.key,
            if (syncPrimary && pkg > 0) 'remainingSessions': nextRem,
            if (syncPrimary && expired) 'subscriptionStatus': SubscriptionStatus.expired.key,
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
