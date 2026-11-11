import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import 'app_request.dart';

/// Approval chain rules shared by the repository and the UI.
///
/// Off-day booking: Trainer (picks cover) -> Assistant -> Manager.
/// The assistant's approval is final when the manager granted
/// [AssistantPermissions.finalApproveOffDay].
/// Leave: Trainer -> Assistant -> Manager, Assistant -> Manager,
/// Manager -> Director.
abstract final class RequestPolicy {
  static bool canAct(AppRequest r, AppUser u) {
    if (r.createdById == u.uid && r.type == RequestType.leave) return false;
    final sameBranch = u.branchId != null && u.branchId == r.branchId;
    return switch (r.status) {
      RequestStatus.pendingTrainer => u.uid == r.trainerId,
      RequestStatus.pendingAssistant =>
        (u.role.isAssistant || u.role.isManager) && sameBranch || u.role.isDirector,
      RequestStatus.pendingManager => u.role.isManager && sameBranch || u.role.isDirector,
      RequestStatus.pendingDirector => u.role.isDirector,
      _ => false,
    };
  }

  static bool canCancel(AppRequest r, AppUser u) => r.status.isPending && r.createdById == u.uid;

  /// Status after [u] approves (or rejects) [r].
  static RequestStatus next(AppRequest r, AppUser u, {required bool approve}) {
    if (!approve) return RequestStatus.rejected;
    switch (r.status) {
      case RequestStatus.pendingTrainer:
        return RequestStatus.pendingAssistant;
      case RequestStatus.pendingAssistant:
        if (u.role.isManager || u.role.isDirector) return RequestStatus.approved;
        if (r.type == RequestType.offDayBooking && u.permissions.finalApproveOffDay) {
          return RequestStatus.approved;
        }
        return RequestStatus.pendingManager;
      case RequestStatus.pendingManager:
      case RequestStatus.pendingDirector:
        return RequestStatus.approved;
      default:
        return r.status;
    }
  }

  /// First stage of a leave request depending on who asks.
  static RequestStatus leaveEntry(UserRole role) => switch (role) {
    UserRole.trainer => RequestStatus.pendingAssistant,
    UserRole.assistant => RequestStatus.pendingManager,
    UserRole.fitnessManager => RequestStatus.pendingDirector,
    _ => RequestStatus.pendingManager,
  };
}
