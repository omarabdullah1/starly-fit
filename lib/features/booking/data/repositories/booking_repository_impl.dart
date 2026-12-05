import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../models/training_session.dart';
import 'booking_repository.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  List<TrainingSession> _sortedAsc(Iterable<TrainingSession> items) =>
      items.toList()
        ..sort((a, b) {
          final d = a.dayKey.compareTo(b.dayKey);
          return d != 0 ? d : a.hour.compareTo(b.hour);
        });

  List<TrainingSession> _sortedDesc(Iterable<TrainingSession> items) =>
      items.toList()..sort((a, b) => b.startAt.compareTo(a.startAt));

  @override
  Stream<List<TrainingSession>> watchTrainerRange(
    String trainerId,
    String fromDay,
    String toDay,
  ) =>
      _sb
          .from(SupabaseTables.sessions)
          .stream(primaryKey: ['id'])
          .eq('trainer_id', trainerId)
          .map(
            (rows) => _sortedAsc(
              rows
                  .map(TrainingSession.fromRow)
                  .where(
                    (s) =>
                        s.dayKey.compareTo(fromDay) >= 0 &&
                        s.dayKey.compareTo(toDay) <= 0,
                  ),
            ),
          );

  @override
  Future<TrainingSession?> getSlot(
    String trainerId,
    String dayKey,
    int hour,
  ) async {
    final row = await _sb
        .from(SupabaseTables.sessions)
        .select()
        .eq('id', SupabaseTables.sessionId(trainerId, dayKey, hour))
        .maybeSingle();
    return row == null ? null : TrainingSession.fromRow(row);
  }

  @override
  Stream<List<TrainingSession>> watchTrainerSessions(String trainerId) => _sb
      .from(SupabaseTables.sessions)
      .stream(primaryKey: ['id'])
      .eq('trainer_id', trainerId)
      .map((rows) => _sortedDesc(rows.map(TrainingSession.fromRow)));

  @override
  Stream<List<TrainingSession>> watchClientSessions(String clientId) => _sb
      .from(SupabaseTables.sessions)
      .stream(primaryKey: ['id'])
      .map(
        (rows) => _sortedDesc(
          rows
              .map(TrainingSession.fromRow)
              .where((s) => s.clientIds.contains(clientId)),
        ),
      );

  @override
  Future<List<TrainingSession>> fetchBranchRange(
    String? branchId,
    String fromDay,
    String toDay,
  ) async {
    var q = _sb
        .from(SupabaseTables.sessions)
        .select()
        .gte('day_key', fromDay)
        .lte('day_key', toDay);
    if (branchId != null) {
      q = q.eq('branch_id', branchId);
    }
    final rows = await q;
    return _sortedAsc(
      List<Map<String, dynamic>>.from(rows).map(TrainingSession.fromRow),
    );
  }

  @override
  Future<Result<void>> book({
    required AppUser trainer,
    required Client client,
    required String dayKey,
    required int hour,
    required TrainingType type,
  }) =>
      guard(() async {
        final plan = client.planFor(trainer.uid);
        final effectiveType =
            plan?.trainingType ??
            (client.trainerId == trainer.uid ? client.trainingType : type);
        final slotId = SupabaseTables.sessionId(trainer.uid, dayKey, hour);

        await _sb.rpc(
          'book_session',
          params: {
            'p_session_id': slotId,
            'p_trainer_id': trainer.uid,
            'p_trainer_name': trainer.name,
            'p_branch_id': trainer.branchId ?? client.branchId,
            'p_day_key': dayKey,
            'p_hour': hour,
            'p_type': effectiveType.key,
            'p_capacity': effectiveType.capacity,
            'p_client_id': client.id,
            'p_client_name': client.name,
          },
        );
      });

  @override
  Future<Result<void>> cancel(TrainingSession session, String clientId) =>
      guard(() async {
        await _sb.rpc(
          'cancel_session',
          params: {
            'p_session_id': session.id,
            'p_client_id': clientId,
          },
        );
      });

  @override
  Future<Result<void>> complete(
    TrainingSession session,
    List<String> attendedIds,
  ) =>
      guard(() async {
        await _sb.rpc(
          'complete_session',
          params: {
            'p_session_id': session.id,
            'p_attended_ids': attendedIds,
          },
        );
      });
}
