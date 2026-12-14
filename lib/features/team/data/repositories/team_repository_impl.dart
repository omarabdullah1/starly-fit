import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/supabase/supabase_config.dart';
import '../../../../core/supabase/supabase_tables.dart';
import '../../../../core/supabase/supabase_x.dart';
import '../../../../core/utils/auth_identifier.dart';
import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../requests/data/models/app_request.dart';
import '../models/branch.dart';
import 'team_repository.dart';

class TeamRepositoryImpl implements TeamRepository {
  TeamRepositoryImpl({SupabaseClient? client})
      : _sb = client ?? Supabase.instance.client;

  final SupabaseClient _sb;

  List<AppUser> _sortedCrew(List<Map<String, dynamic>> rows) {
    final list = rows
        .map(AppUser.fromRow)
        .where((u) => u.role != UserRole.client)
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Stream<List<AppUser>> watchBranchCrew(String branchId) => _sb
      .from(SupabaseTables.users)
      .stream(primaryKey: ['id'])
      .eq('branch_id', branchId)
      .map(_sortedCrew);

  @override
  Stream<List<AppUser>> watchAllCrew() => _sb
      .from(SupabaseTables.users)
      .stream(primaryKey: ['id'])
      .map(_sortedCrew);

  @override
  Future<List<AppUser>> fetchCrew({String? branchId}) async {
    var query = _sb.from(SupabaseTables.users).select();
    if (branchId != null) {
      query = query.eq('branch_id', branchId);
    }
    final rows = await query;
    return _sortedCrew(List<Map<String, dynamic>>.from(rows));
  }

  @override
  Future<AppUser?> getUser(String uid) async {
    final row = await _sb
        .from(SupabaseTables.users)
        .select()
        .eq('id', uid)
        .maybeSingle();
    return row == null ? null : AppUser.fromRow(row);
  }

  @override
  Stream<AppUser?> watchUser(String uid) => _sb
      .from(SupabaseTables.users)
      .stream(primaryKey: ['id'])
      .eq('id', uid)
      .map((rows) => rows.isEmpty ? null : AppUser.fromRow(rows.first));

  @override
  Stream<List<Branch>> watchBranches() => _sb
      .from(SupabaseTables.branches)
      .stream(primaryKey: ['id'])
      .map((rows) {
        final list = rows.map(Branch.fromRow).toList();
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return list;
      });

  @override
  Future<List<Branch>> fetchBranches() async {
    final rows = await _sb.from(SupabaseTables.branches).select().order('name');
    return List<Map<String, dynamic>>.from(rows).map(Branch.fromRow).toList();
  }

  @override
  Future<Result<void>> saveBranch(Branch branch) => guard(() async {
        if (branch.id.isEmpty) {
          await _sb.from(SupabaseTables.branches).insert({
            ...branch.toRow(),
            'created_at': SbX.iso(DateTime.now()),
          });
        } else {
          await _sb
              .from(SupabaseTables.branches)
              .update(branch.toRow())
              .eq('id', branch.id);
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
  }) =>
      guard(() async {
        final targetBranch = branchId ?? actor.branchId;
        final fnRes = await _sb.functions.invoke(
          SupabaseConfig.manageAccountsFunction,
          body: {
            'action': 'create_crew',
            'name': name.trim(),
            'email': AuthIdentifier.resolveCrewEmail(email),
            'password': password,
            'role': role.key,
            'gender': gender.key,
            if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
            'branchId': ?targetBranch,
          },
        );
        final data = fnRes.data is Map
            ? Map<String, dynamic>.from(fnRes.data as Map)
            : <String, dynamic>{};
        if (fnRes.status >= 400 || data['error'] != null) {
          throw Exception(data['error'] ?? 'Failed to create crew account.');
        }
        final userMap = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'] as Map)
            : <String, dynamic>{};
        return AppUser.fromRow(userMap);
      });

  @override
  Future<Result<void>> updateUser(AppUser user) => guard(() async {
        await _sb
            .from(SupabaseTables.users)
            .update({
              'name': user.name,
              'phone': user.phone,
              'gender': user.gender.key,
              'branch_id': user.branchId,
              'manager_id': user.managerId,
              'active': user.active,
              'schedule': user.schedule.toMap(),
              'cover_trainer_ids': user.coverTrainerIds,
              'off_dates': user.offDates,
              'break_splits': user.breakSplits,
              'break_minutes_per_day': user.breakMinutesPerDay,
              'discount15_unlocked': user.discount15Unlocked,
              'permissions': user.permissions.toMap(),
            })
            .eq('id', user.uid);
      });

  @override
  Future<Result<void>> transfer({
    required AppUser actor,
    required AppUser user,
    required Branch toBranch,
  }) =>
      guard(() async {
        await _sb
            .from(SupabaseTables.users)
            .update({
              'branch_id': toBranch.id,
              'manager_id': toBranch.managerId,
            })
            .eq('id', user.uid);

        if (user.role == UserRole.fitnessManager) {
          await _sb
              .from(SupabaseTables.branches)
              .update({
                'manager_id': user.uid,
                'manager_name': user.name,
              })
              .eq('id', toBranch.id);
        }

        if (user.role == UserRole.trainer) {
          await _sb
              .from(SupabaseTables.clients)
              .update({'branch_id': toBranch.id})
              .eq('trainer_id', user.uid);
        }

        final now = DateTime.now();
        await _sb.from(SupabaseTables.requests).insert({
          'type': RequestType.transfer.key,
          'status': RequestStatus.approved.key,
          'branch_id': user.branchId ?? toBranch.id,
          'created_by_id': actor.uid,
          'created_by_name': actor.name,
          'created_by_role': actor.role.key,
          'created_at': SbX.iso(now),
          'updated_at': SbX.iso(now),
          'target_user_id': user.uid,
          'target_user_name': user.name,
          'to_branch_id': toBranch.id,
          'to_branch_name': toBranch.name,
          'participant_ids': [actor.uid, user.uid],
          'history': [
            RequestEvent(
              byId: actor.uid,
              byName: actor.name,
              role: actor.role.label,
              action: 'Transferred to ${toBranch.name}',
              at: now,
            ).toMap(),
          ],
        });
      });
}
