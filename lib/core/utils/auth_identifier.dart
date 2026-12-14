import 'phone.dart';

/// Resolves short demo usernames (e.g. `ptd`, `fm`, `am`, `cpt`, `mem`) into
/// their corresponding Supabase Auth emails while keeping full emails & phone
/// numbers working unchanged.
abstract final class AuthIdentifier {
  static const String crewDemoDomain = 'gymics.demo';
  static const String demoMemberPhone = '01000000001';

  /// Accepts either a full email (`coach@gym.com`) or a short username (`ptd`).
  static String resolveCrewEmail(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean.contains('@')) return clean;
    return '$clean@$crewDemoDomain';
  }

  /// Accepts `mem`/`member`, a full synthetic email, or a phone number.
  static String resolveMemberEmail(String raw) {
    final clean = raw.trim().toLowerCase();
    if (clean == 'mem' || clean == 'member') {
      return PhoneX.memberEmail(demoMemberPhone);
    }
    if (clean.contains('@')) return clean;
    return PhoneX.memberEmail(clean);
  }
}
