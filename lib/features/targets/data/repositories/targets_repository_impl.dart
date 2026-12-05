import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../team/data/models/branch.dart';
import '../models/branch_target.dart';
import 'targets_repository.dart';

class TargetsRepositoryImpl implements TargetsRepository {
  TargetsRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  @override
  Stream<GymAppConfig> watchAppConfig() => _sb
      .from(SupabaseTables.appSettings)
      .stream(primaryKey: ['id'])
      .eq('id', SupabaseTables.appConfigId)
      .map(
        (rows) =>
            rows.isEmpty ? const GymAppConfig() : GymAppConfig.fromRow(rows.first),
      );

  @override
  Future<GymAppConfig> fetchAppConfig() async {
    final row = await _sb
        .from(SupabaseTables.appSettings)
        .select()
        .eq('id', SupabaseTables.appConfigId)
        .maybeSingle();
    return row == null ? const GymAppConfig() : GymAppConfig.fromRow(row);
  }

  @override
  Future<Result<void>> saveAppConfig(GymAppConfig config) => guard(() async {
        await _sb.from(SupabaseTables.appSettings).upsert(config.toRow());
      });

  @override
  Stream<BranchTarget?> watchBranchTarget(
    String branchId,
    int year,
    int month,
  ) =>
      _sb
          .from(SupabaseTables.targets)
          .stream(primaryKey: ['id'])
          .eq('id', SupabaseTables.targetId(branchId, year, month))
          .map((rows) => rows.isEmpty ? null : BranchTarget.fromRow(rows.first));

  @override
  Stream<List<BranchTarget>> watchMonthTargets(int year, int month) => _sb
      .from(SupabaseTables.targets)
      .stream(primaryKey: ['id'])
      .eq('year', year)
      .map((rows) {
        final list = rows
            .where((r) => (r['month'] as num?)?.toInt() == month)
            .map(BranchTarget.fromRow)
            .toList();
        list.sort(
          (a, b) => a.branchName.toLowerCase().compareTo(b.branchName.toLowerCase()),
        );
        return list;
      });

  @override
  Future<Result<void>> setBranchTarget({
    required Branch branch,
    required int year,
    required int month,
    required double totalTarget,
    required AppUser actor,
  }) =>
      guard(() async {
        final id = SupabaseTables.targetId(branch.id, year, month);
        final existing = await _sb
            .from(SupabaseTables.targets)
            .select()
            .eq('id', id)
            .maybeSingle();
        final current = existing == null ? null : BranchTarget.fromRow(existing);
        final now = DateTime.now();

        final events = [
          ...?current?.events.map((e) => e.toMap()),
          TargetEvent(
            action: 'branch_target',
            summary: 'Set branch target to ${totalTarget.toStringAsFixed(0)} EGP',
            actorId: actor.uid,
            actorName: actor.name,
            actorRole: actor.role.label,
            at: now,
            amount: totalTarget,
          ).toMap(),
        ];

        await _sb.from(SupabaseTables.targets).upsert({
          'id': id,
          'branch_id': branch.id,
          'branch_name': branch.name,
          'year': year,
          'month': month,
          'total_target': totalTarget,
          if (current != null) 'trainer_targets': current.trainerTargets,
          if (current != null) 'trainer_achieved': current.trainerAchieved,
          if (current != null) 'trainer_names': current.trainerNames,
          if (current?.distributionStatus != null)
            'distribution_status': current!.distributionStatus,
          if (current != null && current.pendingTrainerTargets.isNotEmpty)
            'pending_trainer_targets': current.pendingTrainerTargets,
          if (current?.pendingById != null) 'pending_by_id': current!.pendingById,
          if (current?.pendingByName != null)
            'pending_by_name': current!.pendingByName,
          if (current?.pendingAt != null)
            'pending_at': SbX.iso(current!.pendingAt),
          if (current?.distributionNote != null)
            'distribution_note': current!.distributionNote,
          'events': events,
          'updated_by_id': actor.uid,
          'updated_by_name': actor.name,
          'updated_at': SbX.iso(now),
        });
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
  }) =>
      guard(() async {
        final id = SupabaseTables.targetId(branchId, year, month);
        final existing = await _sb
            .from(SupabaseTables.targets)
            .select()
            .eq('id', id)
            .maybeSingle();
        final current = existing == null ? null : BranchTarget.fromRow(existing);
        final now = DateTime.now();

        final sum = trainerTargets.values.fold(0.0, (a, b) => a + b);
        final isAssistant = actor.role.isAssistant;
        final mergedNames = <String, String>{
          ...?current?.trainerNames,
          ...trainerNames,
        };

        final event = TargetEvent(
          action: isAssistant ? 'proposed_distribution' : 'distributed',
          summary: isAssistant
              ? 'Proposed target distribution (${sum.toStringAsFixed(0)} EGP across ${trainerTargets.length} crew)'
              : 'Distributed ${sum.toStringAsFixed(0)} EGP across ${trainerTargets.length} crew',
          actorId: actor.uid,
          actorName: actor.name,
          actorRole: actor.role.label,
          at: now,
          amount: sum,
        ).toMap();

        final events = [
          ...?current?.events.map((e) => e.toMap()),
          event,
        ];

        await _sb.from(SupabaseTables.targets).upsert({
          'id': id,
          'branch_id': branchId,
          'branch_name': branchName,
          'year': year,
          'month': month,
          if (current != null) 'total_target': current.totalTarget,
          if (current != null) 'trainer_achieved': current.trainerAchieved,
          'trainer_names': mergedNames,
          if (isAssistant) ...{
            'trainer_targets': current?.trainerTargets ?? const {},
            'distribution_status': 'pending_manager',
            'pending_trainer_targets': trainerTargets,
            'pending_by_id': actor.uid,
            'pending_by_name': actor.name,
            'pending_at': SbX.iso(now),
            'distribution_note': null,
          } else ...{
            'trainer_targets': trainerTargets,
            'distribution_status': 'approved',
            'pending_trainer_targets': const <String, double>{},
            'pending_by_id': null,
            'pending_by_name': null,
            'pending_at': null,
            'distribution_note': null,
          },
          'events': events,
          'updated_by_id': actor.uid,
          'updated_by_name': actor.name,
          'updated_at': SbX.iso(now),
        });
      });

  @override
  Future<Result<void>> confirmPendingDistribution({
    required BranchTarget target,
    required AppUser manager,
    required bool approve,
    String? note,
  }) =>
      guard(() async {
        final now = DateTime.now();
        final trimmed = note?.trim();
        final event = TargetEvent(
          action: approve ? 'confirmed_distribution' : 'rejected_distribution',
          summary: approve
              ? 'Confirmed target distribution by ${target.pendingByName ?? 'Assistant'}'
              : 'Declined target distribution${trimmed != null && trimmed.isNotEmpty ? ': $trimmed' : ''}',
          actorId: manager.uid,
          actorName: manager.name,
          actorRole: manager.role.label,
          at: now,
          amount: target.pendingDistributedTotal,
        ).toMap();

        final events = [
          ...target.events.map((e) => e.toMap()),
          event,
        ];

        await _sb.from(SupabaseTables.targets).update({
          if (approve) 'trainer_targets': target.pendingTrainerTargets,
          'distribution_status': approve ? 'approved' : 'rejected',
          'pending_trainer_targets': const <String, double>{},
          'pending_by_id': null,
          'pending_by_name': null,
          'pending_at': null,
          'distribution_note':
              (trimmed == null || trimmed.isEmpty) ? null : trimmed,
          'events': events,
          'updated_by_id': manager.uid,
          'updated_by_name': manager.name,
          'updated_at': SbX.iso(now),
        }).eq('id', target.id);
      });

  @override
  Future<void> recordRevenue({
    required String branchId,
    required String trainerId,
    required String trainerName,
    required double amount,
    String? detail,
  }) async {
    if (amount <= 0) return;
    try {
      await _sb.rpc(
        'record_target_revenue',
        params: {
          'p_branch_id': branchId,
          'p_trainer_id': trainerId,
          'p_trainer_name': trainerName,
          'p_amount': amount,
          'p_detail': ?detail,
        },
      );
    } catch (_) {
      // Non-fatal telemetry failure; never block primary workflows.
    }
  }

  @override
  Stream<List<TrainerComment>> watchTrainerComments(String trainerId) => _sb
      .from(SupabaseTables.trainerComments)
      .stream(primaryKey: ['id'])
      .eq('trainer_id', trainerId)
      .map((rows) {
        final list = rows.map(TrainerComment.fromRow).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return list;
      });

  @override
  Future<Result<void>> addTrainerComment({
    required AppUser trainer,
    required AppUser author,
    required String text,
  }) =>
      guard(() async {
        await _sb.from(SupabaseTables.trainerComments).insert({
          'branch_id': trainer.branchId ?? author.branchId ?? '',
          'trainer_id': trainer.uid,
          'author_id': author.uid,
          'author_name': author.name,
          'author_role': author.role.label,
          'text': text.trim(),
          'read': false,
          'created_at': SbX.iso(DateTime.now()),
        });
      });

  @override
  Future<void> markCommentsRead(String trainerId) async {
    await _sb
        .from(SupabaseTables.trainerComments)
        .update({'read': true})
        .eq('trainer_id', trainerId)
        .eq('read', false);
  }
}
