import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_config.dart';
import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/body_metric.dart';
import '../models/client.dart';
import '../models/client_note.dart';
import '../models/subscription_package.dart';
import 'clients_repository.dart';

class ClientsRepositoryImpl implements ClientsRepository {
  ClientsRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  List<Client> _sorted(List<Map<String, dynamic>> rows) {
    final list = rows.map(Client.fromRow).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Stream<List<Client>> watchTrainerClients(String trainerId) => _sb
      .from(SupabaseTables.clients)
      .stream(primaryKey: ['id'])
      .map((rows) {
        final list = rows
            .map(Client.fromRow)
            .where((c) => c.trainerId == trainerId || c.allTrainerIds.contains(trainerId))
            .toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  @override
  Stream<List<Client>> watchBranchClients(String branchId) => _sb
      .from(SupabaseTables.clients)
      .stream(primaryKey: ['id'])
      .eq('branch_id', branchId)
      .map(_sorted);

  @override
  Stream<List<Client>> watchAllClients() => _sb
      .from(SupabaseTables.clients)
      .stream(primaryKey: ['id'])
      .map(_sorted);

  @override
  Stream<Client?> watchClient(String clientId) => _sb
      .from(SupabaseTables.clients)
      .stream(primaryKey: ['id'])
      .eq('id', clientId)
      .map((rows) => rows.isEmpty ? null : Client.fromRow(rows.first));

  @override
  Future<List<Client>> fetchClients({String? branchId}) async {
    var query = _sb.from(SupabaseTables.clients).select();
    if (branchId != null) {
      query = query.eq('branch_id', branchId);
    }
    final rows = await query;
    return _sorted(List<Map<String, dynamic>>.from(rows));
  }

  @override
  Future<Result<String>> createClient(
    Client draft,
    AppUser actor, {
    String? initialPassword,
  }) =>
      guard(() async {
        final fnRes = await _sb.functions.invoke(
          SupabaseConfig.manageAccountsFunction,
          body: {
            'action': 'create_member',
            'client': draft.toProfileMap(),
            if (initialPassword != null && initialPassword.trim().isNotEmpty)
              'initialPassword': initialPassword.trim(),
          },
        );
        final data = fnRes.data is Map
            ? Map<String, dynamic>.from(fnRes.data as Map)
            : <String, dynamic>{};
        if (fnRes.status >= 400 || data['error'] != null) {
          throw Exception(data['error'] ?? 'Could not create member.');
        }
        return data['clientId'] as String;
      });

  @override
  Future<Result<void>> updateClient(Client client) => guard(() async {
        await _sb
            .from(SupabaseTables.clients)
            .update({
              ...client.toProfileRow(),
              'updated_at': SbX.iso(DateTime.now()),
            })
            .eq('id', client.id);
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
  }) =>
      guard(() async {
        final targetTrainerId =
            trainerId ?? (client.trainerId.isNotEmpty ? client.trainerId : actor.uid);
        final targetTrainerName = trainerName ?? client.trainerName ?? actor.name;
        final finalPaid = GymAppConfig.discounted(packagePrice, discountPct);

        await _sb.rpc(
          'activate_subscription',
          params: {
            'p_client_id': client.id,
            'p_trainer_id': targetTrainerId,
            'p_trainer_name': targetTrainerName,
            'p_training_type': trainingType.key,
            'p_package_sessions': packageSessions,
            'p_package_price': packagePrice,
            'p_discount_pct': discountPct,
            'p_paid_amount': finalPaid,
            'p_payment_method': paymentMethod.key,
            'p_detail':
                '${client.name} · $packageSessions sessions (${paymentMethod.label})',
          },
        );
      });

  @override
  Future<Result<void>> confirmSessionCheckIn(
    Client client,
    AppUser actor, {
    String? trainerId,
  }) =>
      guard(() async {
        await _sb.rpc(
          'confirm_session_check_in',
          params: {
            'p_client_id': client.id,
            'p_trainer_id': trainerId ?? actor.uid,
          },
        );
      });

  @override
  Stream<List<BodyMetric>> watchMetrics(String clientId) => _sb
      .from(SupabaseTables.clientMetrics)
      .stream(primaryKey: ['id'])
      .eq('client_id', clientId)
      .map((rows) {
        final list = rows.map(BodyMetric.fromRow).toList();
        list.sort((a, b) => b.date.compareTo(a.date));
        return list;
      });

  @override
  Future<List<BodyMetric>> fetchMetrics(String clientId) async {
    final rows = await _sb
        .from(SupabaseTables.clientMetrics)
        .select()
        .eq('client_id', clientId)
        .order('date', ascending: false);
    return List<Map<String, dynamic>>.from(rows)
        .map(BodyMetric.fromRow)
        .toList();
  }

  @override
  Future<Result<void>> saveMetric(
    String clientId,
    BodyMetric metric,
    AppUser actor, {
    bool isNew = true,
  }) =>
      guard(() async {
        if (isNew || metric.id.isEmpty) {
          final payload = BodyMetric(
            id: '',
            clientId: clientId,
            date: metric.date,
            weightKg: metric.weightKg,
            heightCm: metric.heightCm,
            bmi: metric.bmi,
            bodyFatPct: metric.bodyFatPct,
            bodyFatKg: metric.bodyFatKg,
            muscleMassKg: metric.muscleMassKg,
            bodyWaterKg: metric.bodyWaterKg,
            proteinKg: metric.proteinKg,
            mineralKg: metric.mineralKg,
            visceralFat: metric.visceralFat,
            bmr: metric.bmr,
            waistHipRatio: metric.waistHipRatio,
            inbodyScore: metric.inbodyScore,
            notes: metric.notes,
            enteredBy: actor.uid,
            enteredByName: actor.name,
            enteredByRole: actor.role.label,
          ).toRow(overrideClientId: clientId);

          await _sb.from(SupabaseTables.clientMetrics).insert(payload);

          final clientRow = await _sb
              .from(SupabaseTables.clients)
              .select('metrics_count, xp')
              .eq('id', clientId)
              .maybeSingle();
          final prevCount =
              (clientRow?['metrics_count'] as num?)?.toInt() ?? 0;
          final prevXp = (clientRow?['xp'] as num?)?.toInt() ?? 0;

          await _sb.from(SupabaseTables.clients).update(SbX.compact({
                if (metric.heightCm != null) 'height_cm': metric.heightCm,
                if (metric.weightKg != null) 'weight_kg': metric.weightKg,
                if (metric.bmi != null) 'bmi': metric.bmi,
                if (metric.bodyFatPct != null) 'body_fat_pct': metric.bodyFatPct,
                if (metric.muscleMassKg != null)
                  'muscle_mass_kg': metric.muscleMassKg,
                'metrics_count': prevCount + 1,
                'xp': prevXp + Client.xpPerMetric,
                'last_metric_at': SbX.iso(metric.date),
                'updated_at': SbX.iso(DateTime.now()),
              })).eq('id', clientId);
        } else {
          await _sb
              .from(SupabaseTables.clientMetrics)
              .update({
                ...metric.toRow(overrideClientId: clientId),
                'edited_by': actor.uid,
                'edited_at': SbX.iso(DateTime.now()),
              })
              .eq('id', metric.id);

          final latestRows = await _sb
              .from(SupabaseTables.clientMetrics)
              .select()
              .eq('client_id', clientId)
              .order('date', ascending: false)
              .limit(1);
          if (latestRows.isNotEmpty) {
            final newest = BodyMetric.fromRow(
              Map<String, dynamic>.from(latestRows.first),
            );
            await _sb.from(SupabaseTables.clients).update(SbX.compact({
                  if (newest.heightCm != null) 'height_cm': newest.heightCm,
                  if (newest.weightKg != null) 'weight_kg': newest.weightKg,
                  if (newest.bmi != null) 'bmi': newest.bmi,
                  if (newest.bodyFatPct != null)
                    'body_fat_pct': newest.bodyFatPct,
                  if (newest.muscleMassKg != null)
                    'muscle_mass_kg': newest.muscleMassKg,
                  'last_metric_at': SbX.iso(newest.date),
                })).eq('id', clientId);
          }
        }
      });

  @override
  Future<Result<void>> deleteMetric(String clientId, String metricId) =>
      guard(() async {
        await _sb
            .from(SupabaseTables.clientMetrics)
            .delete()
            .eq('id', metricId);
      });

  @override
  Stream<List<ClientNote>> watchNotes(String clientId) => _sb
      .from(SupabaseTables.clientNotes)
      .stream(primaryKey: ['id'])
      .eq('client_id', clientId)
      .map((rows) {
        final list = rows.map(ClientNote.fromRow).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<Result<void>> addNote(String clientId, ClientNote note) =>
      guard(() async {
        await _sb
            .from(SupabaseTables.clientNotes)
            .insert(note.toRow(overrideClientId: clientId));
      });

  @override
  Future<Result<void>> deleteNote(String clientId, String noteId) =>
      guard(() async {
        await _sb
            .from(SupabaseTables.clientNotes)
            .delete()
            .eq('id', noteId);
      });
}
