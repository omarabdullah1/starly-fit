import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/firebase/firestore_paths.dart';
import '../../../../core/firebase/firestore_x.dart';
import '../../../../core/firebase/secondary_auth.dart';
import '../../../../core/utils/body_math.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/utils/pin_generator.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../models/body_metric.dart';
import '../models/client.dart';
import '../models/client_note.dart';
import 'clients_repository.dart';

/// Firestore-backed member repository.
class ClientsRepositoryImpl implements ClientsRepository {
  ClientsRepositoryImpl({required SecondaryAuth secondaryAuth, FirebaseFirestore? firestore})
    : _secondary = secondaryAuth,
      _db = firestore ?? FirebaseFirestore.instance;

  final SecondaryAuth _secondary;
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
  Future<Result<String>> createClient(Client draft, AppUser actor) => guard(() async {
    final phone = PhoneX.normalize(draft.phone);
    final dup = await _clients.where('phone', isEqualTo: phone).limit(1).get();
    if (dup.docs.isNotEmpty) {
      throw Exception('A member with this phone number already exists.');
    }
    final ref = _clients.doc();
    await ref.set({
      ...draft.toProfileMap(),
      'phone': phone,
      'bmi': BodyMath.bmi(weightKg: draft.weightKg, heightCm: draft.heightCm),
      'hasPin': false,
      'xp': 0,
      'sessionsCompleted': 0,
      'metricsCount': 0,
      'createdBy': actor.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // Seed the first progress point from the registration data.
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
    // Keep the member login profile in sync.
    if (client.authUid != null) {
      await _db.collection(FirestorePaths.users).doc(client.authUid).update({
        'name': client.name,
        'gender': client.gender.key,
        'trainerId': client.trainerId,
        'branchId': client.branchId,
      });
    }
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

    // Refresh the denormalized snapshot from the newest entry.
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

  // ── PIN login ───────────────────────────────────────────────────

  DocumentReference<Map<String, dynamic>> _secret(String clientId) =>
      _db.collection(FirestorePaths.clientSecrets).doc(clientId);

  @override
  Future<String?> readPin(String clientId) async {
    final s = await _secret(clientId).get();
    return FsX.strOrNull(s.data()?['pin']);
  }

  @override
  Future<Result<String>> generatePin(Client client) => guard(() async {
    final pin = PinGenerator.generate();
    final email = PhoneX.memberEmail(client.phone);

    if (client.authUid == null) {
      // First PIN: create the member's Firebase Auth login.
      final uid = await _secondary.createAccount(email: email, password: pin);
      final batch = _db.batch();
      batch.set(_db.collection(FirestorePaths.users).doc(uid), {
        'role': UserRole.client.key,
        'name': client.name,
        'phone': PhoneX.normalize(client.phone),
        'gender': client.gender.key,
        'branchId': client.branchId,
        'trainerId': client.trainerId,
        'clientId': client.id,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(_clients.doc(client.id), {'authUid': uid, 'hasPin': true});
      batch.set(_secret(client.id), {
        'pin': pin,
        'phone': PhoneX.normalize(client.phone),
        'branchId': client.branchId,
        'trainerId': client.trainerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return pin;
    }

    // Regenerate: rotate the existing login password.
    final current = await readPin(client.id);
    if (current == null) {
      throw Exception('Current PIN not found; cannot rotate.');
    }
    await _secondary.changePassword(email: email, currentPassword: current, newPassword: pin);
    await _secret(client.id).update({'pin': pin, 'updatedAt': FieldValue.serverTimestamp()});
    return pin;
  });
}
