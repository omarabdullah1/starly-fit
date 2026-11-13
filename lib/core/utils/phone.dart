/// Phone normalization + mapping to the synthetic Firebase Auth email used
/// for member (client) phone + PIN logins.
abstract final class PhoneX {
  // Kept from the original Gymanagy name so existing member PIN logins keep working.
  static const _memberDomain = 'members.gymanagy.app';

  static String normalize(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static String memberEmail(String rawPhone) => 'm${normalize(rawPhone)}@$_memberDomain';
}
