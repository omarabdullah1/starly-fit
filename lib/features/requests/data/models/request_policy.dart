import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import 'app_request.dart';

/// Approval chain rules shared by the repository and the UI.
///
/// Off-day booking:
///   Trainer (picks cover) -> [Member, only when asked to join a group]
///   -> Cover trainer -> Manager (or an Assistant the manager granted
///   [AssistantPermissions.finalApproveOffDay]).
///   A cover decline sends the request back to the trainer to pick another.
/// Leave: Trainer -> Assistant -> Manager, Assistant -> Manager,
/// Manager -> Director.
abstract final class RequestPolicy {
  static bool canAct(AppRequest r, AppUser u) {
    if (r.createdById == u.uid && r.type == RequestType.leave) return false;
    final sameBranch = u.branchId != null && u.branchId == r.branchId;
    final offDay = r.type == RequestType.offDayBooking;
    return switch (r.status) {
      RequestStatus.pendingTrainer => u.uid == r.trainerId,
      RequestStatus.pendingMember => u.uid == r.createdById,
      RequestStatus.pendingCover => u.uid == r.coverTrainerId,
      RequestStatus.pendingAssistant =>
        (u.role.isAssistant || u.role.isManager) && sameBranch || u.role.isDirector,
      RequestStatus.pendingManager =>
        u.role.isManager && sameBranch ||
            u.role.isDirector ||
            (offDay && u.role.isAssistant && sameBranch && u.permissions.finalApproveOffDay),
      RequestStatus.pendingDirector => u.role.isDirector,
      _ => false,
    };
  }

  static bool canCancel(AppRequest r, AppUser u) => r.status.isPending && r.createdById == u.uid;

  /// Status after [u] approves (or rejects) [r]. For the trainer stage of an
  /// off-day request the repository may override this after checking the
  /// cover trainer's hour (group confirmation or auto-cancel).
  static RequestStatus next(AppRequest r, AppUser u, {required bool approve}) {
    if (r.type == RequestType.offDayBooking) {
      return switch (r.status) {
        RequestStatus.pendingTrainer =>
          approve ? RequestStatus.pendingCover : RequestStatus.rejected,
        RequestStatus.pendingMember =>
          approve ? RequestStatus.pendingCover : RequestStatus.cancelled,
        // Cover declines: back to the trainer to choose someone else.
        RequestStatus.pendingCover =>
          approve ? RequestStatus.pendingManager : RequestStatus.pendingTrainer,
        RequestStatus.pendingManager => approve ? RequestStatus.approved : RequestStatus.rejected,
        _ => r.status,
      };
    }
    if (!approve) return RequestStatus.rejected;
    return switch (r.status) {
      RequestStatus.pendingAssistant =>
        u.role.isManager || u.role.isDirector
            ? RequestStatus.approved
            : RequestStatus.pendingManager,
      RequestStatus.pendingManager || RequestStatus.pendingDirector => RequestStatus.approved,
      _ => r.status,
    };
  }

  /// First stage of a leave request depending on who asks.
  static RequestStatus leaveEntry(UserRole role) => switch (role) {
    UserRole.trainer => RequestStatus.pendingAssistant,
    UserRole.assistant => RequestStatus.pendingManager,
    UserRole.fitnessManager => RequestStatus.pendingDirector,
    _ => RequestStatus.pendingManager,
  };

  /// Ordered stage labels for the progress stepper.
  static List<String> stages(AppRequest r) {
    if (r.type == RequestType.offDayBooking) {
      return ['Requested', 'Trainer', if (r.joinsGroup) 'Member', 'Cover', 'Manager', 'Booked'];
    }
    return switch (r.createdByRole) {
      'trainer' => ['Requested', 'Assistant', 'Manager', 'Approved'],
      'fitness_manager' => ['Requested', 'Director', 'Approved'],
      _ => ['Requested', 'Manager', 'Approved'],
    };
  }

  /// Index of the current stage in [stages] (finished requests point past
  /// the last stage they reached).
  static int stageIndex(AppRequest r) {
    final s = stages(r);
    int at(String label) => s.indexOf(label);
    return switch (r.status) {
      RequestStatus.pendingTrainer => at('Trainer'),
      RequestStatus.pendingMember => at('Member'),
      RequestStatus.pendingCover => at('Cover'),
      RequestStatus.pendingAssistant => at('Assistant'),
      RequestStatus.pendingManager => at('Manager'),
      RequestStatus.pendingDirector => at('Director'),
      RequestStatus.approved => s.length - 1,
      _ => -1,
    };
  }
}
