import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import 'app_request.dart';

/// Approval chain rules shared by the repository and the UI.
abstract final class RequestPolicy {
  static bool canAct(AppRequest r, AppUser u, {DateTime? now}) {
    if (r.createdById == u.uid &&
        (r.type == RequestType.leave || r.type == RequestType.scheduleChange)) {
      return false;
    }
    final sameBranch = u.branchId != null && u.branchId == r.branchId;
    final offDay = r.type == RequestType.offDayBooking;
    final memberTransfer = r.type == RequestType.clientTransfer;
    final current = now ?? DateTime.now();

    return switch (r.status) {
      RequestStatus.pendingTrainer =>
        u.uid == r.trainerId ||
            ((r.type == RequestType.subscriptionRenewal || r.type == RequestType.coachJoin) &&
                r.paymentMethod == 'instapay' &&
                u.role.isDirector),
      RequestStatus.pendingMember => u.uid == r.createdById,
      RequestStatus.pendingCover => u.uid == r.coverTrainerId,
      RequestStatus.pendingAssistant =>
        (u.role.isAssistant || u.role.isManager) && sameBranch || u.role.isDirector,
      RequestStatus.pendingManager =>
        u.role.isManager && sameBranch ||
            u.role.isDirector ||
            (offDay && u.role.isAssistant && sameBranch && u.permissions.finalApproveOffDay) ||
            (memberTransfer &&
                u.role.isAssistant &&
                sameBranch &&
                u.permissions.canApproveTransferOn(current)),
      RequestStatus.pendingDirector => u.role.isDirector,
      _ => false,
    };
  }

  /// Only the Fitness Director may reject an InstaPay payment and convert it to Cash.
  static bool canConvertInstaPayToCash(AppRequest r, AppUser u) =>
      (r.type == RequestType.subscriptionRenewal ||
          (r.type == RequestType.coachJoin && r.coachAccepted)) &&
      r.status == RequestStatus.pendingTrainer &&
      r.paymentMethod == 'instapay' &&
      u.role.isDirector;

  static bool canCancel(AppRequest r, AppUser u) => r.status.isPending && r.createdById == u.uid;

  static RequestStatus next(AppRequest r, AppUser u, {required bool approve}) {
    if (r.type == RequestType.offDayBooking) {
      return switch (r.status) {
        RequestStatus.pendingTrainer =>
          approve ? RequestStatus.pendingCover : RequestStatus.rejected,
        RequestStatus.pendingMember =>
          approve ? RequestStatus.pendingCover : RequestStatus.cancelled,
        RequestStatus.pendingCover =>
          approve ? RequestStatus.pendingManager : RequestStatus.pendingTrainer,
        RequestStatus.pendingManager => approve ? RequestStatus.approved : RequestStatus.rejected,
        _ => r.status,
      };
    }
    if (r.type == RequestType.coachJoin) {
      if (!approve) return RequestStatus.rejected;
      return switch (r.status) {
        RequestStatus.pendingTrainer =>
          r.coachAccepted ? RequestStatus.approved : RequestStatus.pendingMember,
        RequestStatus.pendingMember => RequestStatus.pendingTrainer,
        _ => r.status,
      };
    }
    if (r.type == RequestType.subscriptionRenewal) {
      return approve ? RequestStatus.approved : RequestStatus.rejected;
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

  static RequestStatus leaveEntry(UserRole role) => switch (role) {
    UserRole.trainer => RequestStatus.pendingAssistant,
    UserRole.assistant => RequestStatus.pendingManager,
    UserRole.fitnessManager => RequestStatus.pendingDirector,
    _ => RequestStatus.pendingManager,
  };

  static List<String> stages(AppRequest r) {
    if (r.type == RequestType.offDayBooking) {
      return ['Requested', 'Trainer', if (r.joinsGroup) 'Member', 'Cover', 'Manager', 'Booked'];
    }
    if (r.type == RequestType.coachJoin) {
      return ['Requested', 'Accepted', 'Payment', 'Active'];
    }
    if (r.type == RequestType.subscriptionRenewal) {
      return ['Requested', 'Trainer', 'Active'];
    }
    if (r.type == RequestType.discountUnlock) {
      return ['Requested', 'Director', 'Unlocked'];
    }
    if (r.type == RequestType.clientTransfer) {
      return ['Requested', 'Manager', 'Transferred'];
    }
    if (r.type == RequestType.scheduleChange) {
      return ['Requested', 'Assistant', 'Manager', 'Updated'];
    }
    if (r.type == RequestType.coachOnboarding) {
      return ['Requested', 'Manager', 'Active'];
    }
    return switch (r.createdByRole) {
      'trainer' => ['Requested', 'Assistant', 'Manager', 'Approved'],
      'fitness_manager' => ['Requested', 'Director', 'Approved'],
      _ => ['Requested', 'Manager', 'Approved'],
    };
  }

  static int stageIndex(AppRequest r) {
    final s = stages(r);
    int at(String label) => s.indexOf(label);
    if (r.type == RequestType.coachJoin) {
      return switch (r.status) {
        RequestStatus.pendingTrainer => r.coachAccepted ? at('Payment') : at('Accepted'),
        RequestStatus.pendingMember => at('Payment'),
        RequestStatus.approved => s.length - 1,
        _ => -1,
      };
    }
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
