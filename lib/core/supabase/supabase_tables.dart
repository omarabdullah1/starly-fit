/// Centralized Supabase table names and deterministic composite ID helpers.
abstract class SupabaseTables {
  static const branches = 'branches';
  static const users = 'users';
  static const clients = 'clients';
  static const clientMetrics = 'client_metrics';
  static const clientNotes = 'client_notes';
  static const sessions = 'sessions';
  static const requests = 'requests';
  static const breaks = 'breaks';
  static const delegations = 'delegations';
  static const targets = 'targets';
  static const trainerComments = 'trainer_comments';
  static const appSettings = 'app_settings';

  static const appConfigId = 'app_config';

  /// Deterministic slot document ID: `<trainerId>_<YYYYMMDD>_<HH>`.
  static String sessionId(String trainerId, String dayKey, int hour) =>
      '${trainerId}_${dayKey}_${hour.toString().padLeft(2, '0')}';

  /// Deterministic monthly branch target ID: `<branchId>_<YYYY>_<MM>`.
  static String targetId(String branchId, int year, int month) =>
      '${branchId}_${year}_${month.toString().padLeft(2, '0')}';
}
