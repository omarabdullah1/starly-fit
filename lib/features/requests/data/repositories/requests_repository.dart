import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../clients/data/models/client.dart';
import '../models/app_request.dart';

/// Contract for approval workflows.
abstract interface class RequestsRepository {
  /// Requests relevant to [user] (own, assigned or branch-wide by role).
  Stream<List<AppRequest>> watchFor(AppUser user);

  /// Member asks to train on their trainer's day off.
  Future<Result<void>> createOffDayRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required String dayKey,
    required int hour,
    required TrainingType type,
    String? note,
  });

  /// Crew leave request; optionally appoints a trainer as break approver.
  Future<Result<void>> createLeaveRequest({
    required AppUser actor,
    required String fromDay,
    required String toDay,
    String? reason,
    AppUser? breakApprover,
  });

  /// Approves / rejects the current stage.
  Future<Result<void>> decide({
    required AppRequest request,
    required AppUser actor,
    required bool approve,
    AppUser? coverTrainer,
    String? note,
  });

  Future<Result<void>> cancel(AppRequest request, AppUser actor);
}
