import 'dart:typed_data';

import '../../../../core/utils/result.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../clients/data/models/client.dart';
import '../../../clients/data/models/subscription_package.dart';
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

  /// Member scans a coach's QR code while signed in and requests to join them.
  Future<Result<void>> createCoachJoinRequest({
    required AppUser trainer,
    required Client client,
    required AppUser actor,
    required TrainingType trainingType,
    String? note,
  });

  /// Member selects payment method on an accepted coach-join request.
  Future<Result<void>> submitJoinPayment({
    required AppRequest request,
    required AppUser actor,
    required PaymentMethod paymentMethod,
    Uint8List? receiptBytes,
  });

  /// Member requests subscription renewal (Cash or InstaPay with screenshot).
  Future<Result<void>> createRenewalRequest({
    required Client client,
    required AppUser actor,
    required int packageSessions,
    required double packagePrice,
    required PaymentMethod paymentMethod,
    String? trainerId,
    String? trainerName,
    Uint8List? receiptBytes,
    String? note,
  });

  /// Trainer asks the Director to unlock the 15% discount tier.
  Future<Result<void>> createDiscountUnlockRequest({
    required AppUser trainer,
    Client? client,
    String? reason,
  });

  /// Request to transfer a member (and remaining sessions) to another trainer.
  Future<Result<void>> createClientTransferRequest({
    required Client client,
    required AppUser fromTrainer,
    required AppUser toTrainer,
    required AppUser actor,
    required bool permanent,
    String? fromDay,
    String? toDay,
    required String reason,
  });

  /// Trainer request to change working shift / hours.
  Future<Result<void>> createScheduleChangeRequest({
    required AppUser trainer,
    required WorkSchedule requested,
    required String reason,
  });

  /// Approves / rejects the current stage.
  /// For renewals, trainer may pass [discountPct].
  /// For coach-join acceptance, trainer passes [packageSessions], [packagePrice], [discountPct].
  Future<Result<void>> decide({
    required AppRequest request,
    required AppUser actor,
    required bool approve,
    AppUser? coverTrainer,
    int? packageSessions,
    double? packagePrice,
    int? discountPct,
    WorkSchedule? approvedSchedule,
    UserRole? approvedRole,
    String? note,
  });

  /// Director-only: rejects InstaPay payment on a renewal and converts it to Cash.
  Future<Result<void>> convertInstaPayToCash({
    required AppRequest request,
    required AppUser director,
    String? note,
  });

  Future<Result<void>> cancel(AppRequest request, AppUser actor);
}
