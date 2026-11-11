import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../models/branch.dart';

/// Contract for crew accounts, branches and transfers.
abstract interface class TeamRepository {
  Stream<List<AppUser>> watchBranchCrew(String branchId);
  Stream<List<AppUser>> watchAllCrew();
  Future<List<AppUser>> fetchCrew({String? branchId});
  Future<AppUser?> getUser(String uid);
  Stream<AppUser?> watchUser(String uid);

  Stream<List<Branch>> watchBranches();
  Future<List<Branch>> fetchBranches();
  Future<Result<void>> saveBranch(Branch branch);

  /// Creates a crew login + profile without signing out the creator.
  Future<Result<AppUser>> createCrew({
    required AppUser actor,
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required Gender gender,
    String? phone,
    String? branchId,
  });

  /// Updates profile fields (schedule, cover list, permissions, etc.).
  Future<Result<void>> updateUser(AppUser user);

  /// Moves a crew member (and a trainer's members) to another branch.
  Future<Result<void>> transfer({
    required AppUser actor,
    required AppUser user,
    required Branch toBranch,
  });
}
