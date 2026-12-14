/// Central route names for GYMICS.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String crewLogin = '/login/crew';
  static const String memberLogin = '/login/member';
  static const String memberQrJoin = '/join/member';
  static const String coachQrJoin = '/join/coach';

  /// Member home shell (lobby / book / progress / profile).
  static const String member = '/member';

  /// Crew home shell (tabs depend on role).
  static const String crew = '/crew';

  static const String clients = '/clients';
  static const String clientNew = '/clients/new';
  static const String client = '/clients/:id';
  static const String clientEdit = '/clients/:id/edit';
  static const String clientMetric = '/clients/:id/metric';

  static const String crewNew = '/team/new';
  static const String crewMember = '/team/:uid';
  static const String schedule = '/schedule/:uid';
  static const String branches = '/branches';
  static const String leaderboard = '/leaderboard';
  static const String leave = '/leave';
  static const String breaks = '/breaks';
  static const String trainerHistory = '/history/trainer/:uid';
  static const String memberHistory = '/history/member/:id';
  static const String branchHistory = '/history/branch';

  static const String renewal = '/member/renewal';
  static const String targets = '/targets';
  static const String trainerTarget = '/targets/trainer/:uid';
  static const String directorSettings = '/settings/director';
  static const String reports = '/reports';

  static const authRoutes = {welcome, crewLogin, memberLogin, memberQrJoin, coachQrJoin};

  static String clientDetails(String id) => '/clients/$id';
  static String clientEditPath(String id) => '/clients/$id/edit';
  static String clientMetricPath(String id) => '/clients/$id/metric';
  static String crewDetails(String uid) => '/team/$uid';
  static String schedulePath(String uid) => '/schedule/$uid';
  static String trainerHistoryPath(String uid) => '/history/trainer/$uid';
  static String memberHistoryPath(String id) => '/history/member/$id';
  static String trainerTargetPath(String uid) => '/targets/trainer/$uid';
}
