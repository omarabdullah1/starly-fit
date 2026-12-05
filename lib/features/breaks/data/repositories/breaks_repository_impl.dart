import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/date_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/break_record.dart';
import 'breaks_repository.dart';

/// Supabase-backed break repository.
///
/// Rules: a trainer gets [AppUser.breakMinutesPerDay] minutes split into
/// [AppUser.breakSplits] breaks, never during the first or last working hour.
class BreaksRepositoryImpl implements BreaksRepository {
  BreaksRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  List<BreakRecord> _sortBreaks(Iterable<BreakRecord> items) =>
      items.toList()..sort((a, b) => a.requestedAt.compareTo(b.requestedAt));

  @override
  Stream<List<BreakRecord>> watchTrainerDay(String trainerId, String dayKey) =>
      _sb
          .from(SupabaseTables.breaks)
          .stream(primaryKey: ['id'])
          .eq('trainer_id', trainerId)
          .map(
            (rows) => _sortBreaks(
              rows.map(BreakRecord.fromRow).where((b) => b.dayKey == dayKey),
            ),
          );

  @override
  Stream<List<BreakRecord>> watchBranchDay(String branchId, String dayKey) => _sb
      .from(SupabaseTables.breaks)
      .stream(primaryKey: ['id'])
      .eq('branch_id', branchId)
      .map(
        (rows) => _sortBreaks(
          rows.map(BreakRecord.fromRow).where((b) => b.dayKey == dayKey),
        ),
      );

  @override
  Future<List<BreakRecord>> fetchBranchRange(
    String? branchId,
    String fromDay,
    String toDay,
  ) async {
    var q = _sb
        .from(SupabaseTables.breaks)
        .select()
        .gte('day_key', fromDay)
        .lte('day_key', toDay);
    if (branchId != null) q = q.eq('branch_id', branchId);
    final rows = await q;
    return _sortBreaks(
      List<Map<String, dynamic>>.from(rows).map(BreakRecord.fromRow),
    );
  }

  @override
  Future<Result<void>> requestBreak(AppUser trainer, List<BreakRecord> today) =>
      guard(() async {
        final now = DateTime.now();
        final dayKey = DateX.dayKey(now);
        final s = trainer.schedule;
        if (trainer.isOffOn(now, dayKey)) {
          throw Exception('You are off today.');
        }
        if (now.hour < s.startHour || now.hour >= s.endHour) {
          throw Exception('Breaks are only during your working hours.');
        }
        if (now.hour == s.startHour || now.hour == s.endHour - 1) {
          throw Exception('No breaks in the first or last hour of your shift.');
        }
        if (today.any(
          (b) =>
              b.status == BreakStatus.pending ||
              b.status == BreakStatus.active,
        )) {
          throw Exception('You already have a break pending or running.');
        }
        final taken = today.where(
          (b) =>
              b.status == BreakStatus.completed ||
              b.status == BreakStatus.active,
        );
        if (taken.length >= trainer.breakSplits) {
          throw Exception('All ${trainer.breakSplits} breaks used today.');
        }
        final used = taken.fold<int>(0, (acc, b) => acc + b.usedMinutes);
        final remaining = trainer.breakMinutesPerDay - used;
        if (remaining <= 0) throw Exception('No break minutes left today.');

        final record = BreakRecord(
          id: '',
          trainerId: trainer.uid,
          trainerName: trainer.name,
          branchId: trainer.branchId ?? '',
          dayKey: dayKey,
          status: BreakStatus.pending,
          requestedAt: now,
          plannedMinutes:
              remaining < trainer.minutesPerBreak ? remaining : trainer.minutesPerBreak,
        );
        await _sb.from(SupabaseTables.breaks).insert(record.toRow());
      });

  @override
  Future<Result<void>> approve(BreakRecord record, AppUser actor) =>
      guard(() async {
        if (record.trainerId == actor.uid) {
          throw Exception('You cannot approve your own break.');
        }
        await _sb
            .from(SupabaseTables.breaks)
            .update({
              'status': BreakStatus.active.key,
              'decided_by_id': actor.uid,
              'decided_by_name': actor.name,
              'started_at': SbX.iso(DateTime.now()),
            })
            .eq('id', record.id);
      });

  @override
  Future<Result<void>> reject(BreakRecord record, AppUser actor) => guard(
        () => _sb
            .from(SupabaseTables.breaks)
            .update({
              'status': BreakStatus.rejected.key,
              'decided_by_id': actor.uid,
              'decided_by_name': actor.name,
            })
            .eq('id', record.id),
      );

  @override
  Future<Result<void>> end(BreakRecord record) => guard(
        () => _sb
            .from(SupabaseTables.breaks)
            .update({
              'status': BreakStatus.completed.key,
              'ended_at': SbX.iso(DateTime.now()),
            })
            .eq('id', record.id),
      );

  @override
  Future<Result<void>> cancel(BreakRecord record) => guard(
        () => _sb.from(SupabaseTables.breaks).delete().eq('id', record.id),
      );

  // ── Delegations ─────────────────────────────────────────────────

  List<BreakDelegation> _sortDelegations(Iterable<BreakDelegation> items) =>
      items.where((d) => d.active).toList()
        ..sort((a, b) => b.fromDay.compareTo(a.fromDay));

  @override
  Stream<List<BreakDelegation>> watchDelegations(String branchId) => _sb
      .from(SupabaseTables.delegations)
      .stream(primaryKey: ['id'])
      .eq('branch_id', branchId)
      .map((rows) => _sortDelegations(rows.map(BreakDelegation.fromRow)));

  @override
  Stream<List<BreakDelegation>> watchDelegationsFor(String trainerId) => _sb
      .from(SupabaseTables.delegations)
      .stream(primaryKey: ['id'])
      .eq('delegate_id', trainerId)
      .map((rows) => _sortDelegations(rows.map(BreakDelegation.fromRow)));

  @override
  Future<Result<void>> createDelegation({
    required AppUser actor,
    required AppUser delegate,
    required String fromDay,
    required String toDay,
    String? reason,
  }) =>
      guard(() async {
        if (actor.role.isAssistant && !actor.permissions.delegateBreakApprover) {
          throw Exception('Your manager has not granted delegation permission.');
        }
        if (toDay.compareTo(fromDay) < 0) {
          throw Exception('End date must be after start date.');
        }
        final delegation = BreakDelegation(
          id: '',
          branchId: actor.branchId ?? delegate.branchId ?? '',
          delegateId: delegate.uid,
          delegateName: delegate.name,
          fromDay: fromDay,
          toDay: toDay,
          createdById: actor.uid,
          createdByName: actor.name,
          reason: reason,
        );
        await _sb.from(SupabaseTables.delegations).insert({
          ...delegation.toRow(),
          'created_at': SbX.iso(DateTime.now()),
        });
      });

  @override
  Future<Result<void>> revokeDelegation(String id) => guard(
        () => _sb
            .from(SupabaseTables.delegations)
            .update({'active': false})
            .eq('id', id),
      );
}
