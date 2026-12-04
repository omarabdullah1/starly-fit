/// Firestore collection names (single source of truth).
abstract final class FirestorePaths {
  /// Crew + member profiles keyed by Firebase Auth uid.
  static const String users = 'users';

  /// Gym branches.
  static const String branches = 'branches';

  /// Global app configuration (package prices, InstaPay link).
  static const String settings = 'settings';

  /// Monthly branch & trainer revenue targets (`{branchId}_{yyyyMM}`).
  static const String targets = 'targets';

  /// Direct manager comments to trainers.
  static const String trainerComments = 'trainer_comments';

  /// Member (client) records. Sub-collections: `metrics`, `notes`.
  static const String clients = 'clients';
  static const String metrics = 'metrics';
  static const String notes = 'notes';

  /// One doc per trainer/day/hour slot: `{trainerId}_{yyyyMMdd}_{HH}`.
  static const String sessions = 'sessions';

  /// Approval workflows (off-day bookings, leaves, renewals, discounts, transfers, schedule changes).
  static const String requests = 'requests';

  /// Trainer break requests.
  static const String breaks = 'breaks';

  /// Temporary break-approver delegations.
  static const String delegations = 'delegations';

  static String sessionId(String trainerId, String dayKey, int hour) =>
      '${trainerId}_${dayKey.replaceAll('-', '')}_${hour.toString().padLeft(2, '0')}';

  static String targetId(String branchId, int year, int month) =>
      '${branchId}_${year}_${month.toString().padLeft(2, '0')}';
}
