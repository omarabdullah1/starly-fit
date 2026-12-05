import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../../team/data/models/branch.dart';
import '../models/branch_target.dart';

/// Contract for Director app config, branch/trainer targets and manager comments.
abstract interface class TargetsRepository {
  Stream<GymAppConfig> watchAppConfig();
  Future<GymAppConfig> fetchAppConfig();
  Future<Result<void>> saveAppConfig(GymAppConfig config);

  Stream<BranchTarget?> watchBranchTarget(String branchId, int year, int month);
  Stream<List<BranchTarget>> watchMonthTargets(int year, int month);

  Future<Result<void>> setBranchTarget({
    required Branch branch,
    required int year,
    required int month,
    required double totalTarget,
    required AppUser actor,
  });

  Future<Result<void>> distributeTrainerTargets({
    required String branchId,
    required String branchName,
    required int year,
    required int month,
    required Map<String, double> trainerTargets,
    required Map<String, String> trainerNames,
    required AppUser actor,
  });

  /// Fitness Manager / Director confirms or declines a target distribution
  /// submitted by an authorized Assistant.
  Future<Result<void>> confirmPendingDistribution({
    required BranchTarget target,
    required AppUser manager,
    required bool approve,
    String? note,
  });

  Future<void> recordRevenue({
    required String branchId,
    required String trainerId,
    required String trainerName,
    required double amount,
    String? detail,
  });

  Stream<List<TrainerComment>> watchTrainerComments(String trainerId);
  Future<Result<void>> addTrainerComment({
    required AppUser trainer,
    required AppUser author,
    required String text,
  });
  Future<void> markCommentsRead(String trainerId);
}
