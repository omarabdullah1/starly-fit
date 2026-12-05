/// Phone normalization + mapping to the synthetic Auth email used
/// for member (client) phone + password logins.
abstract final class PhoneX {
  // Kept from the original Gymanagy domain so existing member accounts keep working.
  static const _memberDomain = 'members.gymanagy.app';

  static String normalize(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static String memberEmail(String rawPhone) => 'm${normalize(rawPhone)}@$_memberDomain';
}
