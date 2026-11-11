import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../models/break_record.dart';

/// Contract for trainer breaks and break-approver delegations.
abstract interface class BreaksRepository {
  Stream<List<BreakRecord>> watchTrainerDay(String trainerId, String dayKey);
  Stream<List<BreakRecord>> watchBranchDay(String branchId, String dayKey);
  Future<List<BreakRecord>> fetchBranchRange(String? branchId, String fromDay, String toDay);

  /// "Raise hand": validates the daily rules and files a pending break.
  Future<Result<void>> requestBreak(AppUser trainer, List<BreakRecord> today);

  Future<Result<void>> approve(BreakRecord record, AppUser actor);
  Future<Result<void>> reject(BreakRecord record, AppUser actor);
  Future<Result<void>> end(BreakRecord record);
  Future<Result<void>> cancel(BreakRecord record);

  Stream<List<BreakDelegation>> watchDelegations(String branchId);
  Stream<List<BreakDelegation>> watchDelegationsFor(String trainerId);
  Future<Result<void>> createDelegation({
    required AppUser actor,
    required AppUser delegate,
    required String fromDay,
    required String toDay,
    String? reason,
  });
  Future<Result<void>> revokeDelegation(String id);
}
