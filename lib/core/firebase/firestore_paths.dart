/// Firestore collection names (single source of truth).
abstract final class FirestorePaths {
  /// Crew + member profiles keyed by Firebase Auth uid.
  static const String users = 'users';

  /// Gym branches.
  static const String branches = 'branches';

  /// Member (client) records. Sub-collections: `metrics`, `notes`.
  static const String clients = 'clients';
  static const String metrics = 'metrics';
  static const String notes = 'notes';

  /// Member PIN codes, readable by crew only.
  static const String clientSecrets = 'client_secrets';

  /// One doc per trainer/day/hour slot: `{trainerId}_{yyyyMMdd}_{HH}`.
  static const String sessions = 'sessions';

  /// Approval workflows (off-day bookings, leaves, transfers).
  static const String requests = 'requests';

  /// Trainer break requests.
  static const String breaks = 'breaks';

  /// Temporary break-approver delegations.
  static const String delegations = 'delegations';

  static String sessionId(String trainerId, String dayKey, int hour) =>
      '${trainerId}_${dayKey.replaceAll('-', '')}_${hour.toString().padLeft(2, '0')}';
}
